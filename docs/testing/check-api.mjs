import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { fixture, audit } from "./check-demo.mjs";
import { root } from "../../scripts/mysql.mjs";
const { db, name, cfg } = await fixture();
let child;
try {
  // Separate disposable DB and server: test writes never touch demo data.
  child = spawn(process.execPath, ["highlands-server/dist/main.js"], {
    cwd: root,
    windowsHide: true,
    env: {
      ...process.env,
      PORT: "3101",
      DB_NAME: name,
      DB_USER: "root",
      DB_PASSWORD: cfg.password,
    },
    stdio: ["ignore", "pipe", "pipe"],
  });
  let output = "";
  child.stdout.on("data", (x) => (output += x));
  child.stderr.on("data", (x) => (output += x));
  const base = "http://127.0.0.1:3101/api/";
  async function api(p, method = "GET", body, expected = 200) {
    const r = await fetch(base + p, {
      method,
      headers: { "Content-Type": "application/json" },
      ...(body ? { body: JSON.stringify(body) } : {}),
    });
    const x = await r.json();
    assert.equal(r.status, expected, JSON.stringify(x));
    return x;
  }
  let ready = false;
  for (let i = 0; i < 60; i++) {
    try {
      const r = await fetch(base + "health");
      if (r.ok) {
        ready = true;
        break;
      }
    } catch {}
    await new Promise((r) => setTimeout(r, 250));
  }
  assert.ok(ready, output);
  const lookup = await api("lookups");
  assert.equal(lookup.customers.length, 20);
  const products = await api("products");
  assert.equal(products.length, 23);
  assert.ok(
    products
      .find((p) => p.Ma_SP === "1")
      .Bang_gia.some((p) => p.Ten_size === "XS"),
  );
  const orders = await api("orders");
  const cart = orders.find((o) => o.Trang_thai === "GIO_HANG");
  const customer = cart.Ma_KH,
    order = cart.Ma_HD;
  const added = await api(
    `orders/${order}/items`,
    "POST",
    { customer, product: 12, quantity: 2 },
    201,
  );
  const item = added.MA_CHI_TIET;
  assert.ok(item);
  await api(`orders/${order}/items/${item}`, "PUT", {
    customer,
    quantity: 3,
    note: "API test",
  });
  const rows = await api(`orders/${order}/items?customer=${customer}`);
  assert.equal(rows.find((x) => x.Ma_chi_tiet === item).Thanh_tien, 135000);
  await api(
    `orders/${order}/items/${item}`,
    "PUT",
    { customer, quantity: 0 },
    400,
  );
  await api(
    `orders/${order}/items/${item}`,
    "PUT",
    { customer: 999, quantity: 1 },
    400,
  );
  await api(
    "orders/1/items",
    "POST",
    { customer: 1, product: 12, quantity: 1 },
    400,
  );
  await api(`orders/${order}/items/${item}?customer=${customer}`, "DELETE");
  const report = await api(
    "reports/purchases?customer=1&from=2026-09-01&to=2026-11-30&minQuantity=1",
  );
  assert.ok(report.length);
  const summary = await api("reports/customer?customer=1");
  assert.ok(summary.spending > 0);
  assert.ok(summary.vouchers >= 0);
  await api("reports/customer?customer=KH01", "GET", null, 400);
  const before = (await api("loyalty/1")).history.length;
  await api("loyalty/redeem", "POST", { customer: 1, voucher: 16 }, 201);
  assert.equal((await api("loyalty/1")).history.length, before + 1);
  await api(`orders/${order}/status`, "PATCH", {
    status: "CHO_POS_XAC_NHAN",
    payment: 1,
  });
  await api(`orders/${order}/status`, "PATCH", { status: "DANG_CHUAN_BI" });
  await api(`orders/${order}/status`, "PATCH", { status: "HOAN_TAT" });
  await api(`orders/${order}/status`, "PATCH", { status: "HOAN_TAT" }, 400);
  await audit(db);
  console.log(
    "PASS: API health/lookups/menu, CRUD giỏ hàng, lỗi SQL 1644 → HTTP400, báo cáo, 2 hàm, đổi điểm, hoàn tất/khóa đơn.",
  );
} finally {
  if (child && child.exitCode === null) {
    child.kill();
    await once(child, "exit");
  }
  await db.query(`DROP DATABASE \`${name}\``);
  await db.end();
}
