// Select only the six support objects from the single canonical SQL file.
// No table DDL, seed DML or arbitrary statements may pass through this filter.
export const updateTargets = new Map([
  ['PROCEDURE SP_XemVoucherCoTheDung', 'SP_XemVoucherCoTheDung'],
  ['FUNCTION FN_DemVoucherKhaDung', 'FN_DemVoucherKhaDung'],
  ['FUNCTION FN_TongChiTieuKhachHang', 'FN_TongChiTieuKhachHang'],
  ['TRIGGER TRG_HoaDon_Before_insert', 'TRG_HoaDon_Before_insert'],
  ['TRIGGER TRG_HoaDon_Before_delete', 'TRG_HoaDon_Before_delete'],
  ['PROCEDURE SP_AppChuyenTrangThai', 'SP_AppChuyenTrangThai'],
]);
export function selectUpdateStatements(statements) {
  const pairs = new Map([...updateTargets.keys()].map(key => [key, {}]));
  for (const sql of statements) {
    const match = /^(DROP|CREATE)\s+(PROCEDURE|FUNCTION|TRIGGER)\s+(?:IF\s+EXISTS\s+)?([A-Za-z0-9_]+)\b/i.exec(sql);
    if (!match) continue;
    const [, action, type, name] = match;
    const key = `${type.toUpperCase()} ${name}`;
    if (!pairs.has(key)) continue;
    const pair = pairs.get(key), op = action.toUpperCase();
    if (pair[op]) throw new Error(`Trùng định nghĩa ${op} ${key} trong demo.sql.`);
    pair[op] = sql;
  }
  // Validate every pair before executing any DDL.
  for (const [key, pair] of pairs) {
    if (!pair.DROP || !pair.CREATE) throw new Error(`Thiếu DROP/CREATE ${key} trong demo.sql.`);
  }
  return [...pairs.values()].flatMap(pair => [pair.DROP, pair.CREATE]);
}
