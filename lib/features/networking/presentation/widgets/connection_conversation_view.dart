import 'package:file_picker/file_picker.dart';
import '../../../../core/platform/attachment_picker.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/networking_models.dart';
import '../bloc/networking_blocs.dart';
import '../networking_identity.dart';

import 'conversation_body.dart';
import 'conversation_drafts.dart';

class ConnectionConversationView extends StatefulWidget {
  const ConnectionConversationView({super.key, this.postTitle, required this.connection});
  final String? postTitle;
  final Connection connection;
  bool get live => connection.status == 'CONNECTED';

  @override
  State<ConnectionConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<ConnectionConversationView> with WidgetsBindingObserver {
  final _draft = TextEditingController();
  late final String _draftKey;

  /// Written for the user when coming from a post; left untouched, it is not a draft.
  String _opening = '';
  final _scroll = ScrollController();
  final _inputFocus = FocusNode();
  bool _newMessages = false;
  bool _followingLatest = true;
  bool _picking = false;
  String? _attachmentError;
  final List<ChatDraftFile> _files = [];
  bool _forceScroll = false;
  bool get _nearBottom => !_scroll.hasClients || _scroll.position.extentBefore < 80;

  @override
  void initState() {
    super.initState();
    _draftKey = '${ownCompanyId(context)}|${widget.connection.connectionId}';
    final kept = ConversationDrafts.read(_draftKey);
    if (widget.live && widget.postTitle != null) {
      _opening = 'Tôi muốn trao đổi về bài đăng “${widget.postTitle}”. ';
    }
    _draft.text = kept.contains(_opening) ? kept : '$_opening$kept';
    _draft.selection = TextSelection.collapsed(offset: _draft.text.length);
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    _followingLatest = _nearBottom;
    if (_newMessages && _nearBottom) setState(() => _newMessages = false);
  }

  void _toLatest() {
    _followingLatest = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(0);
      if (_newMessages) setState(() => _newMessages = false);
    });
  }

  @override
  void didChangeMetrics() {
    if (_nearBottom) _toLatest();
  }

  Future<void> _send() async {
    final bloc = context.read<ConversationBloc>();
    if (!widget.live || bloc.state.sending || (_draft.text.trim().isEmpty && _files.isEmpty)) {
      return;
    }
    final content = _draft.text;
    _forceScroll = true;
    final files = List<ChatDraftFile>.of(_files);
    if (await bloc.ask(ConversationSendRequested(content, files: files))) {
      if (!mounted) {
        ConversationDrafts.sent(_draftKey, content);
        return;
      }
      if (_draft.text == content) _draft.clear();
      setState(() => _files.removeWhere(files.contains));
      _forceScroll = false;
      _toLatest();
    } else if (mounted) {
      _forceScroll = false;
      context.read<ConnectionDetailBloc>().add(ConnectionDetailLoadRequested());
    }
  }

  Future<void> _pick(String kind) async {
    if (_picking || context.read<ConversationBloc>().state.sending) return;
    if (_files.length >= 5) {
      setState(() => _attachmentError = 'Chỉ thêm được 5 tệp vì mỗi tin nhắn nhận tối đa 5 tệp.');
      return;
    }
    final image = kind == 'image';
    // Pictures come from the camera, the album or the device files; documents from the device files
    // or Drive.
    final source = await _chooseSource(image);
    if (source == null || !mounted) return;
    setState(() {
      _picking = true;
      _attachmentError = null;
    });
    try {
      final PickedAttachment? picked;
      if (source == 'camera') {
        picked = await AttachmentPicker.camera();
      } else if (source == 'album') {
        picked = await AttachmentPicker.album();
      } else if (source == 'drive') {
        picked = await AttachmentPicker.drive(_documentMimeTypes);
      } else {
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: image
              ? ChatFilePolicy.imageExtensions
              : ChatFilePolicy.documentExtensions,
        );
        picked = file == null
            ? null
            : (name: file.name, size: await file.length() ?? 0, bytes: await file.readAsBytes());
      }
      if (picked == null || !mounted) return;
      final invalid = ChatFilePolicy.validate(picked.name, picked.size);
      if (invalid != null) throw StateError(invalid);
      final bytes = picked.bytes;
      if (bytes == null) throw StateError(ChatFilePolicy.sizeMessage);
      final changed = ChatFilePolicy.validate(picked.name, bytes.length);
      if (changed != null) throw StateError(changed);
      setState(() => _files.add(ChatDraftFile(picked!.name, bytes)));
    } catch (error) {
      if (mounted) {
        setState(
          () => _attachmentError = error is StateError
              ? error.message.toString()
              : error is PlatformException && error.code == 'unavailable'
              ? 'Máy chưa cài Google Drive. Hãy chọn từ tệp trên máy.'
              : error is PlatformException && error.code == 'camera_denied'
              ? 'Hãy cho phép BizConnect dùng máy ảnh trong Cài đặt để chụp ảnh.'
              : error is PlatformException && error.code == 'camera_unavailable'
              ? 'Không mở được máy ảnh. Hãy chọn ảnh từ album.'
              : 'Không đọc được tệp. Vui lòng chọn lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  static const _documentMimeTypes = [
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  ];

  Future<String?> _chooseSource(bool image) => showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (image)
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Chụp ảnh'),
              onTap: () => Navigator.pop(sheet, 'camera'),
            ),
          if (image)
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Album ảnh'),
              onTap: () => Navigator.pop(sheet, 'album'),
            ),
          ListTile(
            leading: const Icon(Icons.folder_open_outlined),
            title: Text(image ? 'Chọn từ tệp' : 'Tệp trên máy'),
            onTap: () => Navigator.pop(sheet, 'files'),
          ),
          if (!image)
            ListTile(
              leading: const Icon(Icons.add_to_drive_outlined),
              title: const Text('Google Drive'),
              onTap: () => Navigator.pop(sheet, 'drive'),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  KeyEventResult _onInputKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (_draft.value.composing.isValid) return KeyEventResult.ignored;
    if (HardwareKeyboard.instance.isShiftPressed) {
      if (event is KeyDownEvent) {
        final value = _draft.value;
        final selection = value.selection;
        final start = selection.isValid ? selection.start : value.text.length;
        final end = selection.isValid ? selection.end : value.text.length;
        _draft.value = TextEditingValue(
          text: value.text.replaceRange(start, end, '\n'),
          selection: TextSelection.collapsed(offset: start + 1),
        );
      }
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent) _send();
    return KeyEventResult.handled;
  }

  @override
  void didUpdateWidget(covariant ConnectionConversationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.live && widget.live) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ConversationBloc>().add(const ConversationLoadRequested());
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ConversationDrafts.keep(_draftKey, _draft.text == _opening ? '' : _draft.text);
    _draft.dispose();
    _scroll.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  String? _latestId;

  Future<void> _loadOlder() async {
    final bloc = context.read<ConversationBloc>();
    final offset = _scroll.hasClients ? _scroll.offset : 0.0;
    await bloc.ask(ConversationLoadOlderRequested());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(offset.clamp(0.0, _scroll.position.maxScrollExtent));
      }
    });
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ConversationBloc, ConversationState>(
    listener: (context, state) {
      if (state.messages.isEmpty) return;
      final latest = state.messages.last.messageId;
      if (_latestId == latest) return;
      if (_latestId == null || _nearBottom || _forceScroll) {
        _toLatest();
      } else {
        setState(() => _newMessages = true);
      }
      _latestId = latest;
      _forceScroll = false;
    },
    builder: (context, state) => ConversationBody(
      state: state,
      connection: widget.connection,
      own: ownCompanyId(context),
      scroll: _scroll,
      draft: _draft,
      inputFocus: _inputFocus,
      onInputKey: _onInputKey,
      onSend: _send,
      onPick: _pick,
      onRemove: (file) => setState(() {
        _files.remove(file);
        _attachmentError = null;
      }),
      onImageLoaded: () {
        if (_followingLatest) _toLatest();
      },
      onLoadOlder: _loadOlder,
      onLatest: _toLatest,
      newMessages: _newMessages,
      picking: _picking,
      attachmentError: _attachmentError,
      files: _files,
    ),
  );
}
