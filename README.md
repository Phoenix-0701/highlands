# Highlands Coffee — Web khách hàng BTL2

Next.js + NestJS + MySQL 8.4. Database `Highland_coffee`, cổng Docker mặc định 3307. Toàn bộ SQL nằm trong `database/demo.sql`: bản `demo_final.sql` đã chốt và procedure `SP_AppChuyenTrangThai` (18 bảng, 9 procedure, 2 function, 15 trigger). Không có đăng nhập thật: bộ chọn khách chỉ dùng cho demo trên localhost.

## 1. Cập nhật trên máy đang chạy bản cũ (không reset dữ liệu)

1. Sao lưu database bằng Workbench (Structure and Data, procedures/functions, triggers) và sao lưu thư mục dự án nếu cần. Dừng terminal `npm run dev` bằng Ctrl+C, giữ Docker chạy.
2. Giải nén ZIP vào thư mục cha của `highlands-main`, chọn Replace/ghi đè. Nếu thư mục của bạn tên khác, chép **nội dung** bên trong `highlands-main` vào thư mục đó, không tạo một thư mục lồng thêm. Giữ nguyên `.env`, `.env.local`, `node_modules`, Docker volume; ZIP không chứa các file này. Nếu chép đè lên bản cũ, xóa hai file SQL phụ `database/app-support.sql` và `database/customer-web-update.sql` vì bản mới không dùng chúng. Các component giao diện cũ vẫn có thể tồn tại, nhưng trang mới không sử dụng chúng (trừ `ui.tsx`).
3. Mở terminal tại thư mục gốc (có `package.json` và `compose.yaml`). Nếu máy đã cài dependencies và chạy được web cũ thì không cần cài lại. Chạy:

```powershell
npm run db:update
npm run dev
```

`db:update` đọc trực tiếp `database/demo.sql`, chỉ lấy DROP/CREATE của 6 đối tượng: `SP_XemVoucherCoTheDung`, `FN_DemVoucherKhaDung`, `FN_TongChiTieuKhachHang`, `TRG_HoaDon_Before_insert`, `TRG_HoaDon_Before_delete`, `SP_AppChuyenTrangThai`, rồi cấp quyền cho tài khoản trong `.env`. Các routine/trigger khác không được cập nhật bởi lệnh này. Không chạy INSERT seed, DROP DATABASE hay DROP TABLE. Các câu DDL MySQL tự commit; nếu gặp lỗi, đọc thông báo và xử lý trước khi khởi động web. Không chạy đồng thời web khi update.

Mở http://localhost:3000 và F5 nếu thấy giao diện cũ. API health: http://127.0.0.1:3001/api/health.

## 2. Chạy trên máy mới / database sạch

Dùng Node theo yêu cầu package gốc (>=24) và Docker Desktop. Nếu chuyển thư mục mới nhưng muốn giữ database cũ, copy `.env` ở thư mục gốc cũ trước khi chạy setup, cài dependencies nếu cần, Start container MySQL cũ trong Docker Desktop (không chạy db:up tạo container khác), rồi dùng db:update, db:check và chạy web. Chỉ trên máy mới / DB sạch:

```powershell
npm --prefix highlands-server ci
npm --prefix highlands-client ci
npm run setup
npm run db:up
npm run db:import-demo
npm run dev
```

`db:import-demo` từ chối nếu schema `Highland_coffee` đã có bảng. Để reset về seed phải backup trước, dừng web, xóa schema có chủ đích trong Workbench rồi import. Không chạy `docker compose down -v` nếu muốn giữ dữ liệu. Không đưa `.env` lên Git.

## 3. Website mới

- Khách mặc định: Ma_KH=8 nếu có, nếu không dùng khách đầu tiên. Chọn khách bằng dropdown tên và mã khách; đổi khách là tải ngữ cảnh mới.
- Chi nhánh mặc định Ma_CN=1 (Highlands Hóc Môn), không có màn hình chọn chi nhánh. Khi thêm món, backend tìm giỏ `GIO_HANG` của khách tại chi nhánh 1; nếu nhiều giỏ từ dữ liệu cũ thì chọn mã lớn nhất, nếu chưa có thì INSERT header. Giỏ khác chi nhánh vẫn xem được trong lịch sử, không tự chuyển chi nhánh.
- Thực đơn: chỉ món đang bán, lọc danh mục/tìm tên, chọn size/nóng-đá/topping (nước), số lượng/ghi chú. Bánh không có size/topping. Số lượng topping tính trên mỗi ly. Tạo giỏ + `SP_ThemMon` + thêm topping trên cùng connection/transaction; rollback toàn bộ nếu lỗi, khóa theo khách để tránh hai yêu cầu app tạo hai giỏ.
- Hóa đơn: danh sách theo khách, chọn hóa đơn, chi tiết lấy từ `SP_XemChiTietGioHang`, tìm/lọc/sắp xếp, sửa/xóa bằng `SP_SuaMon`/`SP_XoaMon`. Giỏ rỗng vẫn tồn tại; chỉ giỏ được sửa. Muốn đổi size/topping: xóa và thêm lại.
- Voucher: `SP_XemVoucherCoTheDung(Ma_KH,Ma_HD)` trả 2 result set; UI hiển thị tổng sở hữu, chưa dùng còn hạn (function), số đủ điều kiện và danh sách, chọn/bỏ voucher bằng UPDATE `Ma_VCCN`. Giá trị hiển thị lấy từ DB, kể cả tự bỏ voucher khi tổng tiền giảm.
- Vùng mô phỏng POS: chọn/lưu PTTT, cập nhật linh hoạt CHO_POS_XAC_NHAN / DANG_CHUAN_BI / HOAN_TAT / DA_HUY bằng `SP_AppChuyenTrangThai`. Không cho quay về GIO_HANG; sau khi gửi không sửa món/voucher/PTTT; hoàn tất hoặc hủy là kết thúc. Giữ nguyên quy tắc BEFORE UPDATE và HSD đã thống nhất, không ép tuần tự trạng thái.
- Ưu đãi: ví cá nhân, đổi điểm bằng `SP_DoiVoucher`; tài khoản có 2 function, `SP_ThongKeMonDaMua` và lịch sử điểm. Không có trang quản trị hay báo cáo doanh thu ca.
- Giá, tổng, giảm giá, điểm lấy từ MySQL; không tự ghi giá/điểm dẫn xuất. Không có thanh toán thật, xác thực hoặc phân quyền thật.

## 4. Kiểm tra với Workbench

Kết nối 127.0.0.1:3307, root, mật khẩu `MYSQL_ROOT_PASSWORD` trong `.env`. Mở web và Workbench song song. Chỉ chạy lại SELECT để refresh.

```sql
USE Highland_coffee;
SELECT * FROM HOA_DON WHERE Ma_KH=8 ORDER BY Ma_HD DESC;
-- Thay 41 bằng mã hóa đơn thực tế đang hiển thị trên web.
CALL SP_XemChiTietGioHang(8,41);
SELECT * FROM CHON_TOPPING WHERE Ma_HD=41;
CALL SP_XemVoucherCoTheDung(8,41);
SELECT * FROM LICH_SU_DIEM WHERE Ma_HD=41;
SELECT FN_TongChiTieuKhachHang(8), FN_DemVoucherKhaDung(8);
```

Dữ liệu voucher seed có ngày hết hạn cố định. Nếu hết hạn thì UI hiện không có voucher đủ điều kiện là đúng. Đổi điểm lấy voucher nếu khách đủ điểm hoặc chuẩn bị voucher còn hạn trước demo. Định nghĩa function "chưa dùng, còn hạn" không loại voucher đang gắn vào giỏ khác; danh sách đủ điều kiện có loại.

## 5. Kiểm thử

```powershell
npm run db:check
# Sau khi web/backend đang chạy:
npm run test:integration
npm run test:controller
npm run test:sql-update
npm run build
npm test
```

Hai lệnh kiểm tra đầu chỉ đọc dữ liệu, không thay đổi DB. `db:check` kiểm tra 18 bảng, >=5 dòng, chữ ký procedure voucher, kết quả hai function và hai result set. `test:integration` kiểm tra GET API; `test:controller` chạy logic controller với mock (không dùng MySQL). Xem `docs/KICH_BAN_DEMO.md` để kiểm tra nghiệp vụ có thay đổi dữ liệu và BTL2. Lệnh test:db:fresh không còn được quảng bá vì ZIP ban đầu không chứa script đó.

Bản bàn giao có kiểm tra cú pháp TypeScript và JavaScript, logic controller/transaction bằng mock và lọc câu lệnh cập nhật SQL; chưa build đầy đủ hoặc chạy MySQL thật trong môi trường tạo ZIP. Hãy chạy các bước trên để kiểm chứng trên máy của bạn.
