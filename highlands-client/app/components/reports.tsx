"use client";
import { useState } from "react";
import { api, Lookups, money } from "../lib";
type Purchase = {
  Ma_SP: number;
  Ten_SP: string;
  Tong_so_luong_mua: number;
  So_hoa_don: number;
  Tong_tien_mua: number;
};
export function Reports({
  connected,
  lookups,
}: {
  connected: boolean;
  lookups: Lookups;
}) {
  const [customer, setCustomer] = useState("1"),
    [from, setFrom] = useState("2026-09-01"),
    [to, setTo] = useState("2026-11-30"),
    [minimum, setMinimum] = useState("1");
  const [rows, setRows] = useState<Purchase[]>([]),
    [summary, setSummary] = useState<{
      vouchers: number;
      spending: number;
    } | null>(null),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false);
  async function run() {
    setBusy(true);
    setError("");
    try {
      const [r, s] = await Promise.all([
        api<Purchase[]>(
          `reports/purchases?${new URLSearchParams({ customer, from, to, minQuantity: minimum })}`,
        ),
        api<{ vouchers: number; spending: number }>(
          `reports/customer?customer=${customer}`,
        ),
      ]);
      setRows(r);
      setSummary(s);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <section className="panel">
      <div className="section-title">
        <div>
          <h2>Món khách hàng đã mua</h2>
          <p>Thống kê hóa đơn hoàn tất trong khoảng ngày đã chọn.</p>
        </div>
      </div>
      <form
        className="filters"
        onSubmit={(e) => {
          e.preventDefault();
          void run();
        }}
      >
        <label>
          Khách hàng
          <select
            value={customer}
            onChange={(e) => setCustomer(e.target.value)}
          >
            {lookups.customers.map((c) => (
              <option key={c.Ma_KH} value={c.Ma_KH}>
                {c.Ho} {c.Ten}
              </option>
            ))}
          </select>
        </label>
        <label>
          Từ ngày
          <input
            required
            type="date"
            value={from}
            onChange={(e) => setFrom(e.target.value)}
          />
        </label>
        <label>
          Đến ngày
          <input
            required
            type="date"
            value={to}
            onChange={(e) => setTo(e.target.value)}
          />
        </label>
        <label>
          Số lượng tối thiểu
          <input
            required
            type="number"
            min="1"
            step="1"
            value={minimum}
            onChange={(e) => setMinimum(e.target.value)}
          />
        </label>
        <button className="button primary" disabled={!connected || busy}>
          Xem báo cáo
        </button>
      </form>
      {error && (
        <p role="alert" className="inline-warning">
          {error}
        </p>
      )}
      {summary && (
        <div className="report-summary">
          <div>
            <span>VOUCHER CHƯA DÙNG CÒN HẠN</span>
            <strong>{summary.vouchers}</strong>
          </div>
          <div>
            <span>TỔNG CHI TIÊU TOÀN BỘ LỊCH SỬ</span>
            <strong>{money(summary.spending)}</strong>
          </div>
        </div>
      )}
      <div className="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Món</th>
              <th>Số lượng</th>
              <th>Số hóa đơn</th>
              <th>Tiền món trước giảm</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.Ma_SP}>
                <td>{r.Ten_SP}</td>
                <td>{r.Tong_so_luong_mua}</td>
                <td>{r.So_hoa_don}</td>
                <td>{money(r.Tong_tien_mua)}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {!rows.length && (
        <p className="subtle">
          Chưa có kết quả phù hợp. Chọn điều kiện rồi xem báo cáo.
        </p>
      )}
    </section>
  );
}
