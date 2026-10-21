# Hiển thị Markdown trong nội dung AI

Quyết định 20/10/2026: dùng `flutter_markdown_plus` để render CommonMark/GFM bằng widget Flutter trong `core/widgets/ai_markdown.dart`. Dùng lại ở câu trả lời trợ lý và nhận xét matching. Không thay BLoC, API, repository hay dữ liệu.

Giữ tin người dùng ở dạng văn bản thuần. Không render HTML/WebView, không tải ảnh hoặc file từ câu trả lời AI. Chỉ mở liên kết HTTP(S) tuyệt đối, không có thông tin đăng nhập khi người dùng bấm; dùng url_launcher đã có. Hỗ trợ chọn văn bản, layout theo theme và màn hình nhỏ. Dùng parser thay vì xóa dấu bằng regex để không mất dấu có ý nghĩa trong đoạn mã, số lượng hoặc nội dung được escape.

Web dùng `react-markdown`, `remark-gfm`, `remark-breaks` với cùng chính sách tại shared/ui/AiMarkdown.tsx.
