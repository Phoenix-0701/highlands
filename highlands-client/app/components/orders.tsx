"use client";
import { useEffect, useState } from "react";
import { api, Order, Product, money, labels } from "../lib";
import { Modal } from "./ui";
type Item = {
  Ma_chi_tiet: number;
  Ten_SP: string;
  Ten_size: string | null;
  Dang_mon: string | null;
  So_luong: number;
  Don_gia: number;
  Thanh_tien: number;
  Ghi_chu: string | null;
  Danh_sach_topping: string | null;
};
export function Orders({
  connected,
  refresh,
  onChanged,
}: {
  connected: boolean;
  refresh: number;
  onChanged: (m: string) => void;
}) {
  const [orders, setOrders] = useState<Order[]>([]),
    [products, setProducts] = useState<Product[]>([]),
    [payments, setPayments] = useState<{ Ma_PT: string; Ten_PT: string }[]>([]);
  const [selected, setSelected] = useState(""),
    [items, setItems] = useState<Item[]>([]),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false),
    [version, setVersion] = useState(0);
  const [search, setSearch] = useState(""),
    [sort, setSort] = useState("name"),
    [product, setProduct] = useState(""),
    [size, setSize] = useState(""),
    [form, setForm] = useState("Đá"),
    [quantity, setQuantity] = useState("1"),
    [note, setNote] = useState(""),
    [payment, setPayment] = useState("");
  const [editing, setEditing] = useState<Item | null>(null),
    [deleting, setDeleting] = useState<Item | null>(null);
  const order = orders.find((o) => String(o.Ma_HD) === selected),
    chosen = products.find((p) => p.Ma_SP === product),
    editable = order?.Trang_thai === "GIO_HANG";
  useEffect(() => {
    let live = true;
    if (connected)
      Promise.all([
        api<Order[]>("orders"),
        api<Product[]>("products"),
        api<{ payments: { Ma_PT: string; Ten_PT: string }[] }>("lookups"),
      ])
        .then(([o, p, l]) => {
          if (!live) return;
          setOrders(o);
          setProducts(p);
          setPayments(l.payments);
          setSelected(
            (old) =>
              old ||
              String(
                o.find((x) => x.Trang_thai === "GIO_HANG")?.Ma_HD ??
                  o[0]?.Ma_HD ??
                  "",
              ),
          );
        })
        .catch((e) => {
          if (live) setError(e.message);
        });
    return () => {
      live = false;
    };
  }, [connected, refresh, version]);
  useEffect(() => {
    let live = true;
    if (order)
      api<Item[]>(`orders/${order.Ma_HD}/items?customer=${order.Ma_KH}`)
        .then((x) => {
          if (live) setItems(x);
        })
        .catch((e) => {
          if (live) setError(e.message);
        });
    return () => {
      live = false;
    };
  }, [order, version]);
  async function mutate(path: string, method: string, body?: object) {
    setError("");
    setBusy(true);
    try {
      const r = await api<{ message: string }>(path, {
        method,
        ...(body ? { body: JSON.stringify(body) } : {}),
      });
      setEditing(null);
      setDeleting(null);
      setQuantity("1");
      setNote("");
      setVersion((x) => x + 1);
      onChanged(r.message);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  const visible = items
    .filter((i) =>
      i.Ten_SP.toLocaleLowerCase("vi").includes(search.toLocaleLowerCase("vi")),
    )
    .sort((a, b) =>
      sort === "price"
        ? b.Thanh_tien - a.Thanh_tien
        : a.Ten_SP.localeCompare(b.Ten_SP, "vi"),
    );
  return (
    <section className="panel">
      <div className="section-title">
        <div>
          <h2>Hóa đơn & giỏ hàng</h2>
          <p>Chỉ thêm, sửa, xóa món khi đơn còn ở trạng thái giỏ hàng.</p>
        </div>
      </div>
      <div className="filters">
        <label>
          Hóa đơn
          <select
            value={selected}
            onChange={(e) => {
              setItems([]);
              setSelected(e.target.value);
              setError("");
              setEditing(null);
              setDeleting(null);
              setPayment("");
            }}
          >
            {orders.map((o) => (
              <option key={o.Ma_HD} value={o.Ma_HD}>
                #{o.Ma_HD} · {o.Ten_KH} · {labels[o.Trang_thai] ?? o.Trang_thai}
              </option>
            ))}
          </select>
        </label>
        <label>
          Tìm món
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Tên món trong hóa đơn"
          />
        </label>
        <label>
          Sắp xếp
          <select value={sort} onChange={(e) => setSort(e.target.value)}>
            <option value="name">Tên A → Z</option>
            <option value="price">Thành tiền giảm dần</option>
          </select>
        </label>
      </div>
      {error && (
        <p className="inline-warning" role="alert">
          {error}
        </p>
      )}
      {order && (
        <>
          <div className="report-summary">
            <div>
              <span>
                {order.Ten_CN} · {labels[order.Trang_thai]}
              </span>
              <strong>{money(order.Thanh_tien)}</strong>
            </div>
            <div>
              <span>TỔNG / GIẢM</span>
              <strong>
                {money(order.Tong_tien)} / {money(order.So_tien_giam)}
              </strong>
            </div>
          </div>
          {editable && (
            <form
              className="filters"
              onSubmit={(e) => {
                e.preventDefault();
                void mutate(`orders/${order.Ma_HD}/items`, "POST", {
                  customer: order.Ma_KH,
                  product,
                  size: chosen?.Loai_SP === "MON_NUOC" ? size : null,
                  form: chosen?.Loai_SP === "MON_NUOC" ? form : null,
                  quantity,
                  note,
                });
              }}
            >
              <label>
                Món
                <select
                  required
                  value={product}
                  onChange={(e) => {
                    setProduct(e.target.value);
                    setSize("");
                  }}
                >
                  <option value="">Chọn món</option>
                  {products
                    .filter((p) => p.Trang_thai === "Đang bán")
                    .map((p) => (
                      <option key={p.Ma_SP} value={p.Ma_SP}>
                        {p.Ten_SP}
                      </option>
                    ))}
                </select>
              </label>
              {chosen?.Loai_SP === "MON_NUOC" && (
                <>
                  <label>
                    Size
                    <select
                      required
                      value={size}
                      onChange={(e) => setSize(e.target.value)}
                    >
                      <option value="">Chọn size</option>
                      {chosen.Bang_gia.map((g) => (
                        <option key={g.Ma_size} value={g.Ma_size}>
                          {g.Ten_size} · {money(g.Gia_ban)}
                        </option>
                      ))}
                    </select>
                  </label>
                  <label>
                    Dạng món
                    <select
                      value={form}
                      onChange={(e) => setForm(e.target.value)}
                    >
                      <option>Đá</option>
                      <option>Nóng</option>
                    </select>
                  </label>
                </>
              )}
              <label>
                Số lượng
                <input
                  required
                  type="number"
                  min="1"
                  max="2147483647"
                  step="1"
                  value={quantity}
                  onChange={(e) => setQuantity(e.target.value)}
                />
              </label>
              <label>
                Ghi chú
                <input
                  maxLength={255}
                  value={note}
                  onChange={(e) => setNote(e.target.value)}
                />
              </label>
              <button className="button primary" disabled={busy || !product}>
                Thêm món
              </button>
            </form>
          )}
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Món</th>
                  <th>Size / dạng</th>
                  <th>Số lượng</th>
                  <th>Thành tiền</th>
                  <th>Ghi chú / topping</th>
                  <th>Thao tác</th>
                </tr>
              </thead>
              <tbody>
                {visible.map((i) => (
                  <tr key={i.Ma_chi_tiet}>
                    <td>{i.Ten_SP}</td>
                    <td>
                      {i.Ten_size ?? "Tiêu chuẩn"} {i.Dang_mon}
                    </td>
                    <td>{i.So_luong}</td>
                    <td>{money(i.Thanh_tien)}</td>
                    <td>
                      {i.Ghi_chu}
                      <span className="cell-note">{i.Danh_sach_topping}</span>
                    </td>
                    <td>
                      {editable ? (
                        <>
                          <button
                            className="text-button"
                            disabled={busy}
                            onClick={() => {
                              setEditing(i);
                              setQuantity(String(i.So_luong));
                              setNote(i.Ghi_chu ?? "");
                              setError("");
                            }}
                          >
                            Sửa
                          </button>
                          <button
                            className="text-button danger-text"
                            disabled={busy}
                            onClick={() => {
                              setDeleting(i);
                              setError("");
                            }}
                          >
                            Xóa
                          </button>
                        </>
                      ) : (
                        <span>Đã khóa</span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {!visible.length && <p className="subtle">Không có món phù hợp.</p>}
          {!["HOAN_TAT", "DA_HUY"].includes(order.Trang_thai) && (
            <div className="filters">
              {editable && (
                <label>
                  Thanh toán
                  <select
                    value={payment}
                    onChange={(e) => setPayment(e.target.value)}
                  >
                    <option value="">Chọn phương thức</option>
                    {payments.map((p) => (
                      <option key={p.Ma_PT} value={p.Ma_PT}>
                        {p.Ten_PT}
                      </option>
                    ))}
                  </select>
                </label>
              )}
              {(editable
                ? ["CHO_POS_XAC_NHAN", "DA_HUY"]
                : order.Trang_thai === "CHO_POS_XAC_NHAN"
                  ? ["DANG_CHUAN_BI", "DA_HUY"]
                  : ["HOAN_TAT", "DA_HUY"]
              ).map((status) => (
                <button
                  className="button secondary"
                  key={status}
                  disabled={
                    busy || (editable && status !== "DA_HUY" && !payment)
                  }
                  onClick={() => {
                    if (
                      window.confirm(
                        `Chuyển hóa đơn #${order.Ma_HD} sang ${labels[status]}?`,
                      )
                    )
                      void mutate(`orders/${order.Ma_HD}/status`, "PATCH", {
                        status,
                        payment: payment || null,
                      });
                  }}
                >
                  {labels[status]}
                </button>
              ))}
            </div>
          )}
          {editing && (
            <Modal
              title={`Sửa ${editing.Ten_SP}`}
              onClose={() => {
                if (!busy) setEditing(null);
              }}
            >
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  void mutate(
                    `orders/${order.Ma_HD}/items/${editing.Ma_chi_tiet}`,
                    "PUT",
                    { customer: order.Ma_KH, quantity, note },
                  );
                }}
              >
                <div className="modal-content">
                  <label>
                    Số lượng
                    <input
                      required
                      type="number"
                      min="1"
                      step="1"
                      value={quantity}
                      onChange={(e) => setQuantity(e.target.value)}
                    />
                  </label>
                  <label>
                    Ghi chú
                    <input
                      maxLength={255}
                      value={note}
                      onChange={(e) => setNote(e.target.value)}
                    />
                  </label>
                  {error && <p role="alert">{error}</p>}
                </div>
                <div className="modal-footer">
                  <button className="button primary" disabled={busy}>
                    Lưu thay đổi
                  </button>
                </div>
              </form>
            </Modal>
          )}
          {deleting && (
            <Modal
              title="Xóa món khỏi giỏ"
              onClose={() => {
                if (!busy) setDeleting(null);
              }}
            >
              <div className="modal-content">
                <p>Xóa {deleting.Ten_SP} và topping đi kèm khỏi giỏ hàng?</p>
                {error && <p role="alert">{error}</p>}
              </div>
              <div className="modal-footer">
                <button
                  className="button secondary"
                  disabled={busy}
                  onClick={() => setDeleting(null)}
                >
                  Quay lại
                </button>
                <button
                  className="button danger"
                  disabled={busy}
                  onClick={() =>
                    void mutate(
                      `orders/${order.Ma_HD}/items/${deleting.Ma_chi_tiet}?customer=${order.Ma_KH}`,
                      "DELETE",
                    )
                  }
                >
                  Xóa món
                </button>
              </div>
            </Modal>
          )}
        </>
      )}
    </section>
  );
}
