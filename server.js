require('dotenv').config();
const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const mysql = require('mysql2/promise');

const app = express();
app.use(cors());
app.use(express.json());

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'db_reservasipml',
  dateStrings: ['DATE'],
  waitForConnections: true,
  connectionLimit: 10,
});

// Jam operasional dan durasi reservasi (menit sejak tengah malam).
const openingMinute = 12 * 60;
const closingMinute = 24 * 60;
const bookingMinutes = 120;
const intervalMinutes = 30;
const clockTime = minute => [Math.floor(minute / 60) % 24, minute % 60]
  .map(part => String(part).padStart(2, '0')).join(':');
const arrivalTimes = [];
for (let start = openingMinute; start + bookingMinutes <= closingMinute; start += intervalMinutes) {
  arrivalTimes.push(clockTime(start));
}
app.get('/arrival-times', (req, res) => res.json(arrivalTimes));

// ---------- AUTH ----------
app.post('/register', async (req, res) => {
  try {
    const { nama, email, password, role } = req.body;
    if (!nama || !email || !password)
      return res.status(400).json({ message: 'Data tidak lengkap' });

    const userRole = role === 'admin' ? 'admin' : 'pelanggan';
    const hash = await bcrypt.hash(password, 10);
    const [r] = await pool.query(
      'INSERT INTO users (nama, email, password, role) VALUES (?, ?, ?, ?)',
      [nama, email.trim(), hash, userRole]
    );
    res.status(201).json({
      message: 'Registrasi berhasil, silakan masuk',
      id: r.insertId,
      nama,
      email: email.trim(),
      role: userRole,
    });
  } catch (e) {
    if (e.code === 'ER_DUP_ENTRY')
      return res.status(409).json({ message: 'Email sudah terdaftar' });
    res.status(500).json({ message: e.message });
  }
});

app.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password)
      return res.status(400).json({ message: 'Email dan password harus diisi' });

    const [rows] = await pool.query(
      'SELECT id, nama, email, password, role FROM users WHERE email = ?',
      [email.trim()]
    );
    if (rows.length === 0)
      return res.status(401).json({ message: 'Email atau password salah' });

    const user = rows[0];
    const ok = await bcrypt.compare(password, user.password);
    if (!ok) return res.status(401).json({ message: 'Email atau password salah' });

    res.json({
      id: user.id,
      nama: user.nama,
      email: user.email,
      role: user.role || 'pelanggan',
    });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

// ---------- ROOMS ----------
app.get('/rooms', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT * FROM rooms ORDER BY id ASC');
    res.json(rows);
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

app.post('/rooms', async (req, res) => {
  try {
    const { nama_ruangan, kapasitas, harga_per_jam, gambar, deskripsi } = req.body;
    if (!nama_ruangan) return res.status(400).json({ message: 'Nama ruangan wajib diisi' });

    const [r] = await pool.query(
      'INSERT INTO rooms (nama_ruangan, kapasitas, harga_per_jam, gambar, deskripsi) VALUES (?, ?, ?, ?, ?)',
      [nama_ruangan, kapasitas, harga_per_jam, gambar || null, deskripsi || '']
    );
    res.status(201).json({ id: r.insertId, message: 'Ruangan berhasil ditambahkan' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

app.put('/rooms/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { nama_ruangan, kapasitas, harga_per_jam, gambar, deskripsi } = req.body;
    await pool.query(
      'UPDATE rooms SET nama_ruangan = ?, kapasitas = ?, harga_per_jam = ?, gambar = ?, deskripsi = ? WHERE id = ?',
      [nama_ruangan, kapasitas, harga_per_jam, gambar, deskripsi, id]
    );
    res.json({ message: 'Ruangan berhasil diperbarui' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

app.delete('/rooms/:id', async (req, res) => {
  try {
    const { id } = req.params;
    await pool.query('DELETE FROM rooms WHERE id = ?', [id]);
    res.json({ message: 'Ruangan berhasil dihapus' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

// ---------- MENU ----------
app.get('/menu', async (req, res) => {
  try {
    const { kategori } = req.query;
    const [rows] = kategori
      ? await pool.query('SELECT * FROM menu_items WHERE kategori = ? ORDER BY id ASC', [kategori])
      : await pool.query('SELECT * FROM menu_items ORDER BY id ASC');
    res.json(rows);
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

app.post('/menu', async (req, res) => {
  try {
    const { nama, kategori, harga, gambar } = req.body;
    if (!nama || !kategori || !harga)
      return res.status(400).json({ message: 'Data menu tidak lengkap' });

    const [r] = await pool.query(
      'INSERT INTO menu_items (nama, kategori, harga, gambar) VALUES (?, ?, ?, ?)',
      [nama, kategori, harga, gambar || null]
    );
    res.status(201).json({ id: r.insertId, message: 'Menu berhasil ditambahkan' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

app.put('/menu/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { nama, kategori, harga, gambar } = req.body;
    await pool.query(
      'UPDATE menu_items SET nama = ?, kategori = ?, harga = ?, gambar = ? WHERE id = ?',
      [nama, kategori, harga, gambar, id]
    );
    res.json({ message: 'Menu berhasil diperbarui' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

app.delete('/menu/:id', async (req, res) => {
  try {
    const { id } = req.params;
    await pool.query('DELETE FROM menu_items WHERE id = ?', [id]);
    res.json({ message: 'Menu berhasil dihapus' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

// ---------- RESERVATIONS ----------
app.post('/reservations', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    let {
      user_id,
      room_id,
      ruangan_nama,
      customer_name,
      tanggal,
      jam_mulai,
      jam_selesai,
      jumlah_orang,
      catatan,
      items = [],
    } = req.body;

    if (!user_id) return res.status(400).json({ message: 'Pengguna diperlukan' });
    if (!room_id && ruangan_nama) {
      const [[match]] = await conn.query('SELECT id FROM rooms WHERE nama_ruangan = ? LIMIT 1', [ruangan_nama]);
      room_id = match?.id;
    }
    if (!room_id) return res.status(400).json({ message: 'Ruangan tidak tersedia' });

    // Convert tanggal to YYYY-MM-DD if needed
    let dateStr = tanggal;
    if (!dateStr || isNaN(Date.parse(dateStr))) {
      dateStr = new Date().toISOString().split('T')[0];
    } else {
      const d = new Date(dateStr);
      dateStr = d.toISOString().split('T')[0];
    }

    const start = String(jam_mulai || '');
    const startClock = start.length === 8 && start.endsWith(':00') ? start.slice(0, 5) : start;
    if (!arrivalTimes.includes(startClock)) throw new Error('Waktu kedatangan di luar pilihan operasional');
    const [hour, minute] = startClock.split(':').map(Number);
    const startMinute = hour * 60 + minute;
    jam_mulai = startClock;
    jam_selesai = jam_selesai || clockTime(startMinute + bookingMinutes);
    if (!/^([01]\d|2[0-3]):[0-5]\d(:00)?$/.test(jam_selesai)) throw new Error('Jam selesai tidak valid');
    const orangCount = Number(jumlah_orang);

    await conn.beginTransaction();

    const [[room]] = await conn.query('SELECT kapasitas, harga_per_jam FROM rooms WHERE id = ?', [room_id]);
    if (!room) throw new Error('Ruangan tidak tersedia');
    if (!Number.isInteger(orangCount) || orangCount < 1 || orangCount > room.kapasitas) {
      throw new Error('Jumlah pelanggan harus sesuai kapasitas ruangan');
    }
    const minutes = time => {
      const [hours, mins] = time.split(':').map(Number);
      return hours * 60 + mins;
    };
    const endMinute = minutes(jam_selesai) || 24 * 60;
    const duration = endMinute - startMinute;
    if (duration <= 0 || endMinute > closingMinute) throw new Error('Rentang waktu tidak valid');
    let computedTotal = Math.round(Number(room.harga_per_jam) * duration / 60);
    const detail = [];
    for (const item of items) {
      if (!Number.isInteger(item.jumlah) || item.jumlah <= 0) throw new Error('Jumlah menu tidak valid');
      const [[menu]] = await conn.query('SELECT harga FROM menu_items WHERE id = ?', [item.menu_item_id]);
      if (!menu) throw new Error('Menu tidak tersedia');
      const subtotal = Number(menu.harga) * item.jumlah;
      computedTotal += subtotal;
      detail.push([item.menu_item_id, item.jumlah, subtotal]);
    }

        const [r] = await conn.query(
      `INSERT INTO reservations
       (user_id, room_id, customer_name, tanggal, jam_mulai, jam_selesai, jumlah_orang, total_harga, status, catatan)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Menunggu Pembayaran', ?)`,
      [user_id, room_id, customer_name || 'Pelanggan', dateStr, jam_mulai, jam_selesai, orangCount, computedTotal, catatan || '']
    );

        await conn.query(
      'UPDATE reservations SET batas_bayar = DATE_ADD(NOW(), INTERVAL 1 HOUR) WHERE id = ?',
      [r.insertId]
    );

    for (const d of detail) {
      await conn.query(
        'INSERT INTO reservation_items (reservation_id, menu_item_id, jumlah, subtotal) VALUES (?, ?, ?, ?)',
        [r.insertId, ...d]
      );
    }

    await conn.commit();
    res.status(201).json({
      id: r.insertId,
      total_harga: computedTotal,
      message: 'Reservasi berhasil dibuat',
    });
  } catch (e) {
    await conn.rollback();
    res.status(400).json({ message: e.message });
  } finally {
    conn.release();
  }
});

// GET /reservations (If user_id provided: for that user. If omitted: all reservations for Admin!)
app.get('/reservations', async (req, res) => {
  try {
    const { user_id, status } = req.query;

    let sql = `
      SELECT r.*, rm.nama_ruangan, rm.gambar as room_gambar, u.nama as user_nama, u.email as user_email
      FROM reservations r
      LEFT JOIN rooms rm ON rm.id = r.room_id
      LEFT JOIN users u ON u.id = r.user_id
    `;
    const params = [];
    const whereClauses = [];

    if (user_id) {
      whereClauses.push('r.user_id = ?');
      params.push(user_id);
    }
    if (status && status !== 'Semua') {
      whereClauses.push('r.status LIKE ?');
      params.push(`%${status}%`);
    }

    if (whereClauses.length > 0) {
      sql += ' WHERE ' + whereClauses.join(' AND ');
    }
    sql += ' ORDER BY r.tanggal DESC, r.jam_mulai DESC';

    const [reservs] = await pool.query(sql, params);

    for (const r of reservs) {
      const [items] = await pool.query(
        `SELECT ri.jumlah, ri.subtotal, m.nama, m.kategori, m.harga, m.gambar
         FROM reservation_items ri 
         JOIN menu_items m ON m.id = ri.menu_item_id
         WHERE ri.reservation_id = ?`,
        [r.id]
      );
      r.items = items;
    }
    res.json(reservs);
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

// Update status reservasi (Admin Action)
app.put('/reservations/:id/status', async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;
    if (!status) return res.status(400).json({ message: 'Status wajib diisi' });

    await pool.query('UPDATE reservations SET status = ? WHERE id = ?', [status, id]);
    res.json({ message: 'Status reservasi berhasil diperbarui' });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

// Delete reservasi
app.delete('/reservations/:id', async (req, res) => {
  const conn = await pool.getConnection();
  try {
    const { id } = req.params;
    await conn.beginTransaction();
    await conn.query('DELETE FROM reservation_items WHERE reservation_id = ?', [id]);
    await conn.query('DELETE FROM reservations WHERE id = ?', [id]);
    await conn.commit();
    res.json({ message: 'Reservasi berhasil dihapus' });
  } catch (e) {
    await conn.rollback();
    res.status(500).json({ message: e.message });
  } finally {
    conn.release();
  }
});

// ---------- ADMIN STATS ----------
app.get('/admin/stats', async (req, res) => {
  try {
    const [[totalRes]] = await pool.query('SELECT COUNT(*) as count FROM reservations');
    const [[pendingRes]] = await pool.query(
      "SELECT COUNT(*) as count FROM reservations WHERE status LIKE '%Menunggu%' OR status LIKE '%pending%'"
    );
    const [[confirmedRes]] = await pool.query(
      "SELECT COUNT(*) as count FROM reservations WHERE status LIKE '%Berhasil%' OR status LIKE '%dikonfirmasi%'"
    );
    const [[completedRes]] = await pool.query(
      "SELECT COUNT(*) as count FROM reservations WHERE status LIKE '%Selesai%'"
    );
    const [[cancelledRes]] = await pool.query(
      "SELECT COUNT(*) as count FROM reservations WHERE status LIKE '%Batal%'"
    );
    const [[roomCount]] = await pool.query('SELECT COUNT(*) as count FROM rooms');
    const [[menuCount]] = await pool.query('SELECT COUNT(*) as count FROM menu_items');
    const [[revenue]] = await pool.query(
      "SELECT COALESCE(SUM(total_harga), 0) as total FROM reservations WHERE status NOT LIKE '%Batal%'"
    );

    res.json({
      total_reservations: totalRes.count,
      pending_reservations: pendingRes.count,
      confirmed_reservations: confirmedRes.count,
      completed_reservations: completedRes.count,
      cancelled_reservations: cancelledRes.count,
      total_rooms: roomCount.count,
      total_menu: menuCount.count,
      total_revenue: revenue.total,
    });
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

// ---------- ADMIN USERS ----------
app.get('/admin/users', async (req, res) => {
  try {
    const [rows] = await pool.query('SELECT id, nama, email, role FROM users ORDER BY id ASC');
    res.json(rows);
  } catch (e) {
    res.status(500).json({ message: e.message });
  }
});

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`API berjalan di http://localhost:${port}`));

// ============================================================
// backend_pembayaran.js  -> TEMPEL ke server.js (setelah `app` & `db` dibuat)
//
// ASUMSI:
//  - `app`  = instance express, sudah memakai express.json()
//  - `db`   = pool mysql2/promise  (pool.query(sql, params) -> [rows])
//  - tabel  = `reservations` (lihat migration.sql)
// Install: npm i multer
// ============================================================
const multer = require('multer');
const path = require('path');
const fs = require('fs');

// ---------- Upload bukti bayar ----------
const UPLOAD_DIR = path.join(__dirname, 'uploads', 'bukti');
fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const upload = multer({
  storage: multer.diskStorage({
    destination: (_req, _file, cb) => cb(null, UPLOAD_DIR),
    filename: (req, file, cb) => {
      const ext = (path.extname(file.originalname) || '.jpg').toLowerCase();
      cb(null, `bukti_${req.params.id}_${Date.now()}${ext}`);
    },
  }),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB
    fileFilter: (_req, file, cb) => {
    // Cek jenis file berdasarkan tipe (mimetype) ATAU berdasarkan nama file (ekstensi)
    const ext = path.extname(file.originalname).toLowerCase();
    const isImageMime = /^image\/(jpeg|png|webp|jpg)$/.test(file.mimetype);
    const isImageExt = /\.(jpeg|jpg|png|webp)$/.test(ext);

    if (isImageMime || isImageExt) {
      cb(null, true); // Izinkan file lewat
    } else {
      cb(new Error('Format harus JPG/PNG/WEBP')); // Tolak file
    }
  },
});

// File bisa diakses lewat  http://HOST:PORT/uploads/bukti/<nama>
app.use('/uploads', require('express').static(path.join(__dirname, 'uploads')));

// ---------- Auto-batal reservasi yang lewat batas bayar ----------
async function expireOld() {
  await pool.query(
    `UPDATE reservations
        SET status = 'Dibatalkan'
      WHERE status = 'Menunggu Pembayaran'
        AND batas_bayar IS NOT NULL
        AND batas_bayar < NOW()`
  );
}
setInterval(() => expireOld().catch(console.error), 60 * 1000);

// ============================================================
// 1) PATCH untuk endpoint LIST reservasi yang sudah ada (GET /api/reservations)
//    - panggil `await expireOld();` di awal handler
//    - tambahkan kolom ini di SELECT:
//
//      SELECT r.*,
//             GREATEST(TIMESTAMPDIFF(SECOND, NOW(), r.batas_bayar), 0) AS sisa_detik
//        FROM reservations r ...
//
//    (bukti_bayar ikut terbawa lewat r.*)
//
// 2) PATCH untuk endpoint CREATE yang sudah ada (POST /api/reservations)
//    - status awal = 'Menunggu Pembayaran'
//    - setelah INSERT berhasil (result.insertId), jalankan:
//
//      await pool.query(
//        'UPDATE reservations SET batas_bayar = DATE_ADD(NOW(), INTERVAL 1 HOUR) WHERE id = ?',
//        [result.insertId]
//      );
//      return res.json({ id: result.insertId, sisa_detik: 3600 });
//
//    - Sebelum INSERT, sebaiknya cek bentrok meja di server juga
//      (status NOT IN ('Dibatalkan','Selesai') + waktu tumpang tindih),
//      dan balas { message: 'Meja sudah dipesan' } dengan status 409.
// ============================================================

// ---------- 3) Upload bukti bayar ----------
app.post('/reservations/:id/bukti', (req, res) => {
  upload.single('bukti')(req, res, async (err) => {
    try {
      if (err) return res.status(400).json({ message: err.message });
      if (!req.file) return res.status(400).json({ message: 'File bukti wajib diunggah' });

      await expireOld();
      const [rows] = await pool.query(
        'SELECT status FROM reservations WHERE id = ?',
        [req.params.id]
      );
      if (rows.length === 0) {
        fs.unlink(req.file.path, () => {});
        return res.status(404).json({ message: 'Reservasi tidak ditemukan' });
      }
      if (rows[0].status !== 'Menunggu Pembayaran') {
        fs.unlink(req.file.path, () => {});
        const msg =
          rows[0].status === 'Dibatalkan'
            ? 'Batas waktu pembayaran sudah habis, reservasi dibatalkan'
            : 'Reservasi ini tidak sedang menunggu pembayaran';
        return res.status(409).json({ message: msg });
      }

      const publicPath = `/uploads/bukti/${req.file.filename}`;
      await pool.query(
        `UPDATE reservations
            SET bukti_bayar = ?, bukti_bayar_at = NOW(), status = 'Menunggu Verifikasi'
          WHERE id = ?`,
        [publicPath, req.params.id]
      );
      res.json({ ok: true, bukti_bayar: publicPath, status: 'Menunggu Verifikasi' });
    } catch (e) {
      console.error(e);
      res.status(500).json({ message: 'Gagal menyimpan bukti pembayaran' });
    }
  });
});
