require('dotenv').config();
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');

async function setupDatabase() {
  const options = {
    host: process.env.DB_HOST || 'localhost',
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
  };
  const database = process.env.DB_NAME || 'db_reservasipml';
  let conn;
  try {
    conn = await mysql.createConnection({ ...options, database });
  } catch (error) {
    if (error.code !== 'ER_BAD_DB_ERROR') throw error;
    conn = await mysql.createConnection(options);
    await conn.query('CREATE DATABASE IF NOT EXISTS ?? CHARACTER SET utf8mb4', [database]);
    await conn.changeUser({ database });
  }

  await conn.query(`CREATE TABLE IF NOT EXISTS users (
    id INT PRIMARY KEY AUTO_INCREMENT, nama VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE, password VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'pelanggan')`);
  await conn.query(`CREATE TABLE IF NOT EXISTS rooms (
    id INT PRIMARY KEY AUTO_INCREMENT, nama_ruangan VARCHAR(120) NOT NULL,
    kapasitas INT NOT NULL, harga_per_jam INT NOT NULL, gambar VARCHAR(255), deskripsi TEXT)`);
  await conn.query(`CREATE TABLE IF NOT EXISTS menu_items (
    id INT PRIMARY KEY AUTO_INCREMENT, nama VARCHAR(120) NOT NULL,
    kategori VARCHAR(32) NOT NULL, harga INT NOT NULL, gambar VARCHAR(255))`);
  await conn.query(`CREATE TABLE IF NOT EXISTS reservations (
    id INT PRIMARY KEY AUTO_INCREMENT, user_id INT NOT NULL, room_id INT NOT NULL,
    customer_name VARCHAR(100), tanggal DATE NOT NULL, jam_mulai TIME NOT NULL,
    jam_selesai TIME NOT NULL, jumlah_orang INT NOT NULL, total_harga BIGINT NOT NULL,
    status VARCHAR(40) NOT NULL, catatan TEXT, FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (room_id) REFERENCES rooms(id))`);
  await conn.query(`CREATE TABLE IF NOT EXISTS reservation_items (
    reservation_id INT NOT NULL, menu_item_id INT NOT NULL, jumlah INT NOT NULL,
    subtotal BIGINT NOT NULL, FOREIGN KEY (reservation_id) REFERENCES reservations(id),
    FOREIGN KEY (menu_item_id) REFERENCES menu_items(id))`);

  console.log('Connected to MySQL database:', process.env.DB_NAME);

  // 1. Add 'role' column to users if not exists
  const [cols] = await conn.query("SHOW COLUMNS FROM users LIKE 'role'");
  if (cols.length === 0) {
    console.log("Adding 'role' column to users table...");
    await conn.query("ALTER TABLE users ADD COLUMN role VARCHAR(20) NOT NULL DEFAULT 'pelanggan'");
    console.log("Column 'role' added successfully.");
  } else {
    console.log("Column 'role' already exists in users.");
  }

  // 2. Add 'customer_name' and 'catatan' to reservations if not exist
  const [resCols] = await conn.query("SHOW COLUMNS FROM reservations LIKE 'customer_name'");
  if (resCols.length === 0) {
    console.log("Adding 'customer_name' and 'catatan' columns to reservations table...");
    await conn.query("ALTER TABLE reservations ADD COLUMN customer_name VARCHAR(100) NULL");
    await conn.query("ALTER TABLE reservations ADD COLUMN catatan TEXT NULL");
    console.log("Columns added to reservations table.");
  }

  // 3. Make sure existing user has role 'pelanggan'
  await conn.query("UPDATE users SET role = 'pelanggan' WHERE role IS NULL OR role = ''");

  // Provision an administrator only when explicitly configured.
  const { ADMIN_EMAIL, ADMIN_PASSWORD } = process.env;
  if (ADMIN_EMAIL && ADMIN_PASSWORD) {
    const [existing] = await conn.query('SELECT id FROM users WHERE email = ?', [ADMIN_EMAIL]);
    if (!existing.length) {
      const hash = await bcrypt.hash(ADMIN_PASSWORD, 10);
      await conn.query('INSERT INTO users (nama, email, password, role) VALUES (?, ?, ?, ?)',
        ['Administrator', ADMIN_EMAIL, hash, 'admin']);
    }
  }

  await conn.end();
  console.log('Database setup completed successfully!');
}

setupDatabase().catch(err => {
  console.error('Setup failed:', err);
  process.exit(1);
});
