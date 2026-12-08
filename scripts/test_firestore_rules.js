// Run with Firebase emulators:exec --only firestore --project demo-tabebuya.
const assert = require('node:assert/strict');

const host = process.env.FIRESTORE_EMULATOR_HOST;
assert.match(host ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
const project = 'demo-tabebuya';
const database = `projects/${project}/databases/(default)`;
const endpoint = `http://${host}/v1/${database}/documents`;

const string = (value) => ({ stringValue: value });
const integer = (value) => ({ integerValue: String(value) });
const status = (value) => ({ status: string(value) });

function testIdentity(uid) {
  const now = Math.floor(Date.now() / 1000);
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
  const claims = {
    iss: `https://securetoken.google.com/${project}`,
    aud: project,
    sub: uid,
    user_id: uid,
    iat: now,
    exp: now + 3600,
    auth_time: now,
    firebase: { sign_in_provider: 'custom', identities: {} },
  };
  return `${encode({ alg: 'none', typ: 'JWT' })}.${encode(claims)}.`;
}

async function call(label, path, { actor, body, method = 'GET', expected = 200 } = {}) {
  const token = actor === 'seed' ? 'owner' : actor && testIdentity(actor);
  const result = await fetch(`${endpoint}${path}`, {
    method,
    headers: {
      ...(token && { Authorization: `Bearer ${token}` }),
      ...(body && { 'Content-Type': 'application/json' }),
    },
    body: body && JSON.stringify(body),
  });
  const response = await result.text();
  assert.equal(result.status, expected, `${label}: ${response}`);
  console.log(`PASS ${label}`);
}

function create(label, path, actor, fields, expected) {
  return call(label, `/${path}`, { actor, method: 'PATCH', body: { fields }, expected });
}

function update(label, path, actor, fields, mask = Object.keys(fields), expected, serverTime = false) {
  return call(label, ':commit', {
    actor, method: 'POST', expected,
    body: {
      writes: [{
        currentDocument: { exists: true },
        update: { name: `${database}/documents/${path}`, fields },
        updateMask: { fieldPaths: mask },
        ...(serverTime && {
          updateTransforms: [{ fieldPath: 'bukti_dikirim_pada', setToServerValue: 'REQUEST_TIME' }],
        }),
      }],
    },
  });
}

async function main() {
  const path = 'reservations/reservation-test';
  const draft = {
    id: string('reservation-test'), user_id: string('customer'),
    total_harga: integer(300001), ...status('Menunggu Pembayaran'),
  };
  const proof = {
    ...status('Menunggu Verifikasi'),
    metode_pembayaran: string('QRIS'), jenis_pembayaran: string('DP 50%'),
    jumlah_dibayar: integer(150001), bukti_bayar_foto: { bytesValue: 'YWJj' },
  };
  await create('seed test admin', 'users/admin', 'seed', { role: string('admin') });
  await create('seed test customer', 'users/customer', 'seed', { role: string('pelanggan') });
  await create('seed other customer', 'users/other', 'seed', { role: string('pelanggan') });
  await create('customer cannot confirm while creating', path, 'customer', { ...draft, ...status('Berhasil') }, 403);
  await create('customer can create a payable reservation', path, 'customer', draft);
  await call('owner can read reservation', `/${path}`, { actor: 'customer' });
  await call('unrelated customer cannot read reservation', `/${path}`, { actor: 'other', expected: 403 });
  await call('signed-out visitor cannot read reservation', `/${path}`, { expected: 403 });
  await update('admin cannot confirm an unpaid reservation', path, 'admin', status('Berhasil'), undefined, 403);
  await update('incorrect DP is rejected', path, 'customer', { ...proof, jumlah_dibayar: integer(1) }, undefined, 403, true);
  await update('upload cannot change the reservation total', path, 'customer', { ...proof, total_harga: integer(1) }, undefined, 403, true);
  await update('unrelated customer cannot submit a photo', path, 'other', proof, undefined, 403, true);
  await update('owner can submit a DP photo', path, 'customer', proof, undefined, 200, true);
  await update('owner cannot approve own proof', path, 'customer', status('Berhasil'), undefined, 403);
  await call('admin can read proof', `/${path}`, { actor: 'admin' });
  await update('admin can reject proof and clear payment fields', path, 'admin', status('Menunggu Pembayaran'),
    [...Object.keys(proof), 'bukti_dikirim_pada', 'bukti_bayar']);
  await update('owner can resubmit as paid in full', path, 'customer', {
    ...proof, jenis_pembayaran: string('Lunas'), jumlah_dibayar: integer(300001),
  }, undefined, 200, true);
  await update('admin can verify the proof', path, 'admin', status('Berhasil'));
  await update('admin can complete the reservation', path, 'admin', status('Selesai'));
  await create('zero-cost booking can await confirmation', 'reservations/no-charge', 'customer', {
    ...draft, id: string('no-charge'), total_harga: integer(0), ...status('Menunggu Konfirmasi'),
  });
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
