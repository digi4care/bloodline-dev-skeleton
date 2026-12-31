#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp_root=$(mktemp -d)
trap 'rm -rf "$tmp_root"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

assert_file() {
  [ -f "$1" ] || fail "expected file: $1"
}

assert_absent() {
  [ ! -e "$1" ] || fail "unexpected path: $1"
}

assert_rejected() {
  if "$@" >/dev/null 2>&1; then
    fail "expected command to reject: $*"
  fi
}

blood_bin=$(command -v blood) || fail 'blood is required; run inside the project Dev Container.'
openssl_version=$(openssl version) || fail 'OpenSSL is required.'
[[ "$openssl_version" == 'OpenSSL 3.5.10 '* ]] || fail "expected pinned OpenSSL 3.5.10, got: $openssl_version"
openssl list -signature-algorithms | grep -Fq 'ML-DSA-65' || fail 'OpenSSL does not advertise ML-DSA-65.'

private_key="$tmp_root/signing-key.pem"
public_key="$tmp_root/signing-key.pub.pem"
wrong_private_key="$tmp_root/wrong-key.pem"
wrong_public_key="$tmp_root/wrong-key.pub.pem"
binary="$tmp_root/payload.bin"
signature="$tmp_root/payload.bin.sig"

openssl genpkey -algorithm ML-DSA-65 -out "$private_key" >/dev/null 2>&1 || fail 'could not generate disposable ML-DSA-65 test key.'
chmod 600 "$private_key"
openssl pkey -in "$private_key" -pubout -out "$public_key" >/dev/null 2>&1 || fail 'could not export test public key.'
openssl genpkey -algorithm ML-DSA-65 -out "$wrong_private_key" >/dev/null 2>&1 || fail 'could not generate wrong-key fixture.'
openssl pkey -in "$wrong_private_key" -pubout -out "$wrong_public_key" >/dev/null 2>&1 || fail 'could not export wrong-key fixture.'
printf 'Blood PQ signing integration fixture\n' > "$binary"
binary_hash_before=$(sha256sum "$binary" | cut -d ' ' -f 1)

sign_output=$(cd "$repo_root" && "$blood_bin" run src/bin/pq_signing.blood -- sign "$binary" "$private_key" "$signature") || fail 'Blood signer rejected a valid binary/key pair.'
assert_file "$signature"
[ "$(wc -c < "$signature")" -eq 3309 ] || fail 'ML-DSA-65 signature has an unexpected length.'
[[ "$sign_output" == *'signature written'* ]] || fail 'signer did not report success.'
[[ "$sign_output" != *'PRIVATE KEY'* ]] || fail 'signer exposed private-key text.'
[ "$(sha256sum "$binary" | cut -d ' ' -f 1)" = "$binary_hash_before" ] || fail 'signing changed the input binary.'
(cd "$repo_root" && "$blood_bin" run src/bin/pq_signing.blood -- verify "$binary" "$signature" "$public_key") >/dev/null || fail 'valid signature did not verify.'

assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- verify "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$signature" "$wrong_public_key"

modified_binary="$tmp_root/modified.bin"
cp "$binary" "$modified_binary"
printf 'tampered' >> "$modified_binary"
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- verify "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$modified_binary" "$signature" "$public_key"

truncated_signature="$tmp_root/truncated.sig"
head -c 100 "$signature" > "$truncated_signature"
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- verify "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$truncated_signature" "$public_key"
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- verify "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$tmp_root/missing.bin" "$signature" "$public_key"
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- verify "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$tmp_root/missing.sig" "$public_key"
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- verify "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$signature" "$tmp_root/missing-public-key.pem"

failed_signature="$tmp_root/failed.sig"
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- sign "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$tmp_root/missing-key.pem" "$failed_signature"
assert_absent "$failed_signature"

sentinel_key="$tmp_root/sentinel-key.pem"
sentinel_output="$tmp_root/sentinel-output.txt"
printf 'PRIVATE_KEY_SENTINEL\\n' > "$sentinel_key"
if (cd "$repo_root" && "$blood_bin" run src/bin/pq_signing.blood -- sign "$binary" "$sentinel_key" "$tmp_root/sentinel.sig") >"$sentinel_output" 2>&1; then
  fail 'signer accepted invalid private-key material'
fi
if grep -Fq 'PRIVATE_KEY_SENTINEL' "$sentinel_output"; then
  fail 'signer exposed private-key contents in diagnostics'
fi
assert_absent "$tmp_root/sentinel.sig"

existing_signature="$tmp_root/existing.sig"
printf 'existing signature must not be overwritten\n' > "$existing_signature"
existing_signature_before=$(sha256sum "$existing_signature" | cut -d ' ' -f 1)
assert_rejected bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- sign "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$private_key" "$existing_signature"
[ "$(sha256sum "$existing_signature" | cut -d ' ' -f 1)" = "$existing_signature_before" ] || fail 'failed signing changed an existing signature path.'

# A signature path created while OpenSSL is running must not be overwritten.
race_bin="$tmp_root/race-provider"
mkdir "$race_bin"
cat > "$race_bin/openssl" <<'EOF'
#!/bin/sh
printf 'concurrent signature must remain\n' > "$BLOOD_TEST_SIGNATURE_PATH"
dd if=/dev/zero bs=3309 count=1 2>/dev/null
EOF
chmod +x "$race_bin/openssl"
raced_signature="$tmp_root/raced.sig"
if env "PATH=$race_bin:$PATH" "BLOOD_TEST_SIGNATURE_PATH=$raced_signature" bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- sign "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$private_key" "$raced_signature" >/dev/null 2>&1; then
  fail 'signer overwrote a signature created while OpenSSL was running'
fi
[ "$(cat "$raced_signature")" = 'concurrent signature must remain' ] || fail 'signer changed a signature created while OpenSSL was running.'

fake_bin="$tmp_root/no-provider"
mkdir "$fake_bin"
printf '#!/bin/sh\nexit 127\n' > "$fake_bin/openssl"
chmod +x "$fake_bin/openssl"
unavailable_signature="$tmp_root/unavailable.sig"
assert_rejected env "PATH=$fake_bin:$PATH" bash -c 'cd "$1" && "$2" run src/bin/pq_signing.blood -- sign "$3" "$4" "$5"' _ "$repo_root" "$blood_bin" "$binary" "$private_key" "$unavailable_signature"
assert_absent "$unavailable_signature"

printf 'PASS: Blood ML-DSA-65 signing and verification behavior\n'
