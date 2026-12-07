
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

initializeApp({
    credential: applicationDefault(),
    projectId: 'reservasi-restoran-4683a'
});

const db = getFirestore();

const menus = [
    { id: 1, nama: "Nasi Goreng", kategori: "makanan", harga: 20000, gambar: "icegoreng.jpg" },
    { id: 2, nama: "Mie Goreng", kategori: "makanan", harga: 18000, gambar: "miegoreng.jpg" },
    { id: 3, nama: "Es Teh", kategori: "minuman", harga: 5500, gambar: "esteh.jpg" },
    { id: 4, nama: "Kopi Susu", kategori: "minuman", harga: 15000, gambar: "kopisusu.jpg" },
    { id: 5, nama: "Chicken Skin", kategori: "makanan", harga: 12500, gambar: "chikenskin.jpg" },
    { id: 6, nama: "Gorengan Keranjang", kategori: "makanan", harga: 8000, gambar: "gorengan.jpg" },
    { id: 7, nama: "French Fries Mayo", kategori: "makanan", harga: 8500, gambar: "french.jpg" },
    { id: 8, nama: "Calamary", kategori: "makanan", harga: 10000, gambar: "calamary.jpg" },
    { id: 9, nama: "Onion Ring", kategori: "makanan", harga: 15000, gambar: "onion.jpg" },
    { id: 10, nama: "Cheese French Fries", kategori: "makanan", harga: 20000, gambar: "kentangkeju.jpg" },
    { id: 11, nama: "Ice Cream Goreng", kategori: "makanan", harga: 15000, gambar: "icegoreng.jpg" },
    { id: 12, nama: "Cireng", kategori: "makanan", harga: 5000, gambar: "cireng.jpg" },
    { id: 13, nama: "Zaitun Kaya Toast", kategori: "makanan", harga: 15000, gambar: "zaitunkayatoast.jpg" },
    { id: 14, nama: "Zaitun Fritter", kategori: "makanan", harga: 25000, gambar: "zaitunfritte.jpg" },
    { id: 15, nama: "Teh Tarik", kategori: "minuman", harga: 8000, gambar: "tehtarik.jpg" },
    { id: 16, nama: "Susu Tape", kategori: "minuman", harga: 10500, gambar: "susutape.jpg" },
    { id: 17, nama: "Americano", kategori: "minuman", harga: 10000, gambar: "blend.jpg" },
    { id: 18, nama: "Kopi Kalcer", kategori: "minuman", harga: 15000, gambar: "kopikalcer.jpg" },
    { id: 19, nama: "Kopi Butterscott", kategori: "minuman", harga: 20000, gambar: "kopibutter.jpg" },
    { id: 20, nama: "Juz Mangga", kategori: "minuman", harga: 15000, gambar: "juzmangga.jpg" },
    { id: 21, nama: "Juz Apel", kategori: "minuman", harga: 5000, gambar: "juzapel.jpg" },
    { id: 22, nama: "Juz Jambu", kategori: "minuman", harga: 15000, gambar: "juzjambu.jpg" },
    { id: 23, nama: "Juz Timun", kategori: "minuman", harga: 25000, gambar: "juztimun.jpg" }
];

async function seedMenu() {
    try {
        const batch = db.batch();

        for (const menu of menus) {
            const ref = db.collection('menu').doc(String(menu.id));
            batch.set(ref, menu);
        }

        await batch.commit();

        console.log('SUCCESS: 23 menu berhasil dimasukkan ke Firebase!');
        process.exit(0);

    } catch (error) {
        console.error('ERROR:', error);
        process.exit(1);
    }
}

seedMenu();
