# Hóa đơn và phiên thanh toán

Membership purchase rejects an effective amount outside whole VND 1,000..50,000,000 with
422 `PACKAGE_PAYMENT_AMOUNT_UNSUPPORTED` before persisting the purchase. Promotion discounts
are included in that validation. Catalog decimal precision remains unchanged.

Billing reuses the invoice's open checkout across request IDs and returns its original
`clientRequestId` and `payUrl`. Persist the returned request ID. Intent views add nullable
`providerStatus` and `providerAmountPaid`; these observations do not replace the invoice ledger.
After a backend-confirmed FAILED/CANCELLED/EXPIRED attempt with no collected funds, clear the
stored reference to allow a new attempt. Preserve it on transport errors and while money needs reconciliation.

- `DRAFT`: bản nháp, chưa nhận thanh toán.
- `ISSUED`: đã phát hành, chờ thanh toán.
- `PARTIALLY_PAID`: Billing đã xác minh một phần số tiền; chưa kích hoạt quyền lợi.
- `PAID`: Billing đã xác minh đủ tiền; service nghiệp vụ xử lý kích hoạt.
- `VOID`: đã hủy khi chưa thu tiền, không nhận thanh toán mới.

Không còn trạng thái hóa đơn quá hạn, API đánh dấu quá hạn hoặc worker nhắc công nợ. `dueAt` vẫn là mốc snapshot của yêu cầu nguồn và dùng để đối chiếu idempotency; không tự chuyển trạng thái hóa đơn theo thời gian này.

Phiên thanh toán có trạng thái riêng: `CREATED`, `PENDING`, `SUCCEEDED`, `FAILED`, `CANCELLED`, `EXPIRED`. Phiên hết hạn/thất bại không đồng nghĩa hóa đơn đã hủy hoặc đã thanh toán. Web không tự suy diễn thanh toán thành công từ redirect hoặc ngày giờ.

AA chỉ đọc hóa đơn trong tenant của mình. AA được phát hành bản nháp và hủy hóa đơn chưa thu tiền thuộc khoản thu của hiệp hội; không tự sửa trạng thái đã thanh toán hay quản trị hóa đơn phí nền tảng. Các thao tác tiếp tục kiểm tra phiên bản và khóa giao dịch trên BE.

Migration `20261015233018_RetireInvoiceOverdueAndReminders` xóa bảng `PaymentReminder` và cập nhật ba CHECK constraint. Migration dừng nếu có lịch sử quá hạn hoặc nhắc việc chưa hủy, để dữ liệu cũ được xem xét trước. Giữ nguyên migration lịch sử; rollback schema không phục hồi các nhắc việc đã xóa.
