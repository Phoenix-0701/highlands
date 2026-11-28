# Đối chiếu demo.sql và Assignment 2

Đã đọc lại đề trong Downloads: Mô tả BTL2-2 (1).docx. Đề chấp nhận MS SQL Server hoặc MySQL. demo.sql dùng MySQL (AUTO_INCREMENT, DELIMITER, SIGNAL, cursor/handler, utf8mb4_0900_ai_ci), đã nhập thực tế trên MySQL Docker 8.4.

## Đối chiếu yêu cầu

| Phần    | Hiện thực mới                                                                                                           | Kiểm chứng                                                                                                                           |
| ------- | ----------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| 1.1     | 18 bảng với PK, FK, UNIQUE, CHECK; GIA_SIZE thay CHON_SIZE                                                              | Import SQL thành công. Chưa chứng nhận toàn bộ ràng buộc ngữ nghĩa khớp BTL1 trong lần thay DB này.                                  |
| 1.2     | Seed trong demo.sql                                                                                                     | Tất cả 18 bảng có >=5 dòng; 23 sản phẩm, 51 hóa đơn, 98 chi tiết, 25 topping được chọn.                                              |
| 2.1     | SP_ThemMon, SP_SuaMon, SP_XoaMon trên CHI_TIET_HOA_DON                                                                  | CRUD hợp lệ; từ chối số lượng 0, sai khách hàng, sửa đơn đã kết thúc.                                                                |
| 2.2.1   | Trigger chỉ cho tạo đơn tại chi nhánh Mở cửa; chỉ sửa món khi GIO_HANG                                                  | Thông báo nghiệp vụ SQLSTATE 45000 được backend trả HTTP400 (mã MySQL1644).                                                          |
| 2.2.2   | Trigger tính thành tiền chi tiết, tổng hóa đơn, giảm giá, điểm                                                          | Tổng hóa đơn khớp SUM(chi tiết); số dư điểm khớp lịch sử sau seed và sau kiểm thử API.                                               |
| 2.3     | SP_XemChiTietGioHang: JOIN, WHERE, ORDER BY. SP_ThongKeMonDaMua: JOIN, SUM/COUNT/MAX, GROUP BY, HAVING, WHERE, ORDER BY | Màn hình giỏ hàng và báo cáo gọi trực tiếp các thủ tục này.                                                                          |
| 2.4     | FN_DemVoucherKhaDung và FN_TongChiTieuKhachHang                                                                         | Có kiểm tra đầu vào, SELECT, cursor, LOOP, IF. Đã sửa lỗi tên biến nêu dưới đây.                                                     |
| 3.1–3.2 | Màn hình Hóa đơn & giỏ hàng                                                                                             | Thêm/sửa/xóa qua đúng routine câu2.1; tìm kiếm/sắp xếp trên danh sách trả về từ routine câu2.3; chọn hóa đơn là tham số truy vấn DB. |
| 3.3     | Màn hình Báo cáo                                                                                                        | Tham số khách hàng, ngày, số lượng do người dùng nhập; gọi thủ tục thống kê và hai hàm.                                              |

## Lỗi đã phát hiện và sửa

Hai hàm gốc khai báo biến `trang_thai`, trùng tên cột `Trang_thai` trong SELECT của cursor. MySQL ưu tiên biến cục bộ: cursor lấy NULL thay vì trạng thái trong bảng. Kiểm thử phát hiện FN_TongChiTieuKhachHang(1) trả0 trong khi truy vấn đối chiếu trả632500. FN_DemVoucherKhaDung có cùng lỗi.

`app-support.sql` tạo lại hai hàm với biến `v_trang_thai`. File demo.sql được giữ nguyên byte để đối chiếu. Khi nhập bằng Workbench phải chạy demo.sql, rồi app-support.sql. Script db:import-demo làm cả hai tự động.

Backend cũ gọi routine/sử dụng kiểu mã không còn phù hợp. Đã bỏ mã SPxx/KHxx/CNxx ở API, xác thực số nguyên dương, chuyển bảng GIA_SIZE, trả tiền thực thu từ Tong_tien-So_tien_giam, gọi SP_DoiVoucher với đúng2 tham số. Hai báo cáo chuỗi lửa/ưu đãi cũ không còn dùng. Thực đơn hiện chỉ tra cứu; chức năng CRUD chuyển sang chi tiết giỏ hàng theo đúng bảng câu2.1 của file mới.

## Những giới hạn cần phân biệt khi bảo vệ

- Lần này kiểm chứng ứng dụng với đề BTL2 và DB mới, chưa phải chứng nhận mọi ràng buộc của BTL1. Bản demo cho phép cấp voucher quà tặng trực tiếp không trừ điểm; cần giải thích nếu báo cáo BTL1 quy định mọi voucher đều do đổi điểm.
- Hàm số voucher khả dụng theo file gốc chỉ kiểm tra chưa sử dụng và HSD, chưa loại voucher đang gắn giỏ khác. SP_XemVoucherCoTheDung mới kiểm tra cả điều kiện giá trị đơn và voucher đã gắn hóa đơn.
- Voucher trong trigger hóa đơn được kiểm tra hết hạn theo Ngay_tao, còn hàm đếm theo NOW(). Đây là hai mốc thời gian khác nhau trong file gốc.
- SP_ThemMon sinh mã chi tiết bằng MAX+1, chưa khóa giao dịch khi nhiều người thêm cùng lúc. Ứng dụng xử lý lỗi trùng mã nhưng chưa thay đổi thuật toán gốc.
- Database chưa có đăng nhập người dùng; kiểm tra Ma_KH là đối chiếu quan hệ dữ liệu cho bài tập, không phải cơ chế xác thực người dùng production.
- Ràng buộc phân lớp SAN_PHAM/BANH_NGOT/MON_NUOC được kiểm tra khi thêm chi tiết, chưa ngăn mọi thao tác sửa dữ liệu master trực tiếp bằng root. Tài khoản ứng dụng không được DML trực tiếp.

## Demo khi báo cáo

1. Mở Hóa đơn, chọn giỏ41 hoặc45. Thêm bánh; thêm nước có size/dạng. Sửa số lượng, kiểm tra tổng tiền, xóa món và topping liên quan.
2. Mở đơn đã HOAN_TAT để thấy khóa chỉnh sửa; gửi API với số lượng0/sai khách hàng để minh họa validate và lỗi nghiệp vụ.
3. Báo cáo khách1, từ2026-09-01 đến2026-11-30, minQuantity1; quan sát danh sách thống kê và hai kết quả hàm.
4. Điểm & voucher: chọn khách đủ điểm, đổi voucher, kiểm tra số dư và lịch sử.
5. Giải thích CRUD nằm trên CHI_TIET_HOA_DON; menu sản phẩm là dữ liệu tham chiếu.

Các bài kiểm thử tái lập được lưu ở docs/testing; dùng database tạm riêng, không làm thay đổi bộ seed đang phục vụ demo.
