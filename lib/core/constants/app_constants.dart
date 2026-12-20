enum Role {
  owner('Owner', 'Owner'),
  admin('Admin / Kasir', 'Admin'),
  staf('Staf', 'Staf');

  const Role(this.label, this.short);
  final String label;
  final String short;
}

const demoPin = '1234';
const storeName = 'HAMKA SIGNAL · Ciporang';

const categories = ['iPhone', 'Android', 'Lainnya'];
const networks = ['iBox', 'Resmi', 'Inter', 'WiFi Only'];
const imeiStatuses = ['Aktif permanen', 'Aktif 3 bulan', 'Belum aktif'];
const completenessOptions = ['Fullset', 'Batangan'];
const conditions = ['Baru', 'Second'];
const defectParts = ['Layar', 'Port charging', 'Baterai', 'Bodi / casing', 'Kamera', 'Lainnya'];
const accessoryTypes = ['Charger', 'Kabel Data', 'Casing', 'Tempered Glass', 'TWS', 'Lainnya'];
const tenors = [3, 6, 12];

const paymentMethods = [
  ('Cash', 'Bayar tunai atau transfer ke toko'),
  ('Kredivo', 'Pembeli bayar di aplikasi Kredivo'),
  ('SPayLater', 'Pembeli bayar di aplikasi Shopee'),
];
