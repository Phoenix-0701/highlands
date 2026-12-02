// Smoke test against a running backend. All requests are GET; no data is changed.
import assert from 'node:assert/strict';
const base = process.env.BACKEND_URL || 'http://127.0.0.1:3001';
async function get(path) {
  const r = await fetch(`${base}/api/${path}`);
  assert.ok(r.ok, `${path}: HTTP ${r.status} ${await (r.ok?Promise.resolve(''):r.text())}`);
  return r.json();
}
const health = await get('health');
assert.equal(health.connected,true); assert.equal(Number(health.tableCount),18);
const l = await get('lookups'); assert.ok(l.customers.length && l.toppings.length && l.payments.length);
const c = l.customers.find(x=>x.Ma_KH==='8') ?? l.customers[0];
const [p,o,a,s] = await Promise.all([get(`products?status=${encodeURIComponent('Đang bán')}`),get(`orders?customer=${c.Ma_KH}`),get(`loyalty/${c.Ma_KH}`),get(`reports/customer?customer=${c.Ma_KH}`)]);
assert.ok(p.every(x=>x.Trang_thai==='Đang bán'));
assert.ok(o.every(x=>String(x.Ma_KH)===c.Ma_KH));
assert.ok(Array.isArray(a.vouchers)&&Array.isArray(a.history));assert.ok(Number.isFinite(Number(s.spending)));
const cart = o.find(x=>x.Trang_thai==='GIO_HANG');
if(cart){ const items=await get(`orders/${cart.Ma_HD}/items?customer=${c.Ma_KH}`); const v=await get(`orders/${cart.Ma_HD}/vouchers?customer=${c.Ma_KH}`); assert.ok(Array.isArray(items)&&Array.isArray(v.vouchers)); assert.equal(Number(v.So_voucher_du_dieu_kien),v.vouchers.length); }
else console.log('Khách mặc định không có giỏ, bỏ qua kiểm tra voucher trên giỏ.');
console.log('OK API health, lookups, products, orders, loyalty, functions và voucher nếu có giỏ. Không thay đổi dữ liệu.');
