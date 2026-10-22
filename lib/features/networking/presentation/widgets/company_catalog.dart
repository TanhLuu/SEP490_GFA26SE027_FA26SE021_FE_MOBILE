import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/date_format.dart';
import '../../../community/domain/community_models.dart';
import '../../data/networking_repository.dart';
import '../../domain/company_catalog.dart';
import '../../domain/networking_models.dart';
import '../networking_paths.dart';
import 'trade_fields.dart';

class CompanyCatalogSection extends StatefulWidget {
  const CompanyCatalogSection({
    super.key,
    required this.companyId,
    this.tenantId,
    this.owner = false,
  });
  final String companyId;
  final String? tenantId;
  final bool owner;
  @override
  State<CompanyCatalogSection> createState() => _CompanyCatalogSectionState();
}

class _CompanyCatalogSectionState extends State<CompanyCatalogSection> {
  int _page = 1;
  bool _busy = false;
  String? _error;
  late Future<CommunityPage<CompanyCatalogItem>> _future = _load();
  NetworkingRepository get _repository => context.read<NetworkingRepository>();
  Future<CommunityPage<CompanyCatalogItem>> _load() {
    if (!widget.owner && widget.tenantId == null) {
      return Future.error(StateError('Phải chọn hiệp hội.'));
    }
    return _repository.catalog(
      widget.companyId,
      _page,
      tenantId: widget.owner ? null : widget.tenantId,
    );
  }

  @override
  void didUpdateWidget(CompanyCatalogSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        oldWidget.tenantId != widget.tenantId ||
        oldWidget.owner != widget.owner) {
      _page = 1;
      _error = null;
      _future = _load();
    }
  }

  void _reload() => setState(() {
    _future = _load();
  });
  Future<void> _edit([CompanyCatalogItem? item]) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _CatalogEditor(repository: _repository, companyId: widget.companyId, initial: item),
    );
    if (mounted) _reload();
  }

  Future<void> _toggle(CompanyCatalogItem item) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.saveCatalog(
        widget.companyId,
        item.input(status: item.status == 'ACTIVE' ? 'HIDDEN' : 'ACTIVE'),
        itemId: item.id,
      );
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Chưa thay đổi được. Tải lại để kiểm tra dữ liệu và thử lại.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sản phẩm & dịch vụ', style: Theme.of(context).textTheme.titleLarge),
          if (widget.owner) ...[
            const Text('Giới thiệu tới hội viên trong cùng hiệp hội. Mục bị ẩn chỉ bạn nhìn thấy.'),
            FilledButton.icon(
              onPressed: _busy ? null : () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm sản phẩm / dịch vụ'),
            ),
          ],
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          FutureBuilder<CommunityPage<CompanyCatalogItem>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return Column(
                  children: [
                    const Text('Không tải được danh mục.'),
                    TextButton(onPressed: _reload, child: const Text('Thử lại')),
                  ],
                );
              }
              final page = snapshot.requireData;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (page.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Chưa có sản phẩm hoặc dịch vụ.'),
                    ),
                  for (final item in page.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.kind == 'PRODUCT' ? 'Sản phẩm' : 'Dịch vụ'}${widget.owner && item.status == 'HIDDEN' ? ' · Đã ẩn' : ''}',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(item.name, style: Theme.of(context).textTheme.titleMedium),
                          if (item.description != null) Text(item.description!),
                          Text(
                            item.price == null
                                ? 'Giá: liên hệ'
                                : '${formatMoney(item.price!)}${item.unitName == null ? '' : ' / ${item.unitName}'}',
                          ),
                          if (widget.owner)
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: _busy ? null : () => _edit(item),
                                  child: const Text('Sửa'),
                                ),
                                TextButton(
                                  onPressed: _busy ? null : () => _toggle(item),
                                  child: Text(item.status == 'ACTIVE' ? 'Ẩn' : 'Hiện lại'),
                                ),
                              ],
                            ),
                          const Divider(),
                        ],
                      ),
                    ),
                  if (page.totalCount > page.pageSize)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _page == 1 || _busy
                              ? null
                              : () {
                                  _page--;
                                  _reload();
                                },
                          child: const Text('Trước'),
                        ),
                        Text('Trang $_page'),
                        TextButton(
                          onPressed: _page * page.pageSize >= page.totalCount || _busy
                              ? null
                              : () {
                                  _page++;
                                  _reload();
                                },
                          child: const Text('Sau'),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _CatalogEditor extends StatefulWidget {
  const _CatalogEditor({required this.repository, required this.companyId, this.initial});
  final NetworkingRepository repository;
  final String companyId;
  final CompanyCatalogItem? initial;
  @override
  State<_CatalogEditor> createState() => _CatalogEditorState();
}

class _CatalogEditorState extends State<_CatalogEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _description = TextEditingController(text: widget.initial?.description);
  late final _price = TextEditingController(text: widget.initial?.price?.toString());
  late String _kind = widget.initial?.kind ?? 'PRODUCT';
  late String? _unitId = widget.initial?.unitId, _unitName = widget.initial?.unitName;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final item = widget.initial;
    try {
      await widget.repository.saveCatalog(widget.companyId, {
        'kind': _kind,
        'name': _name.text.trim(),
        'description': _description.text.trim().isEmpty ? null : _description.text.trim(),
        'price': _price.text.trim().isEmpty
            ? null
            : num.parse(_price.text.trim().replaceAll(',', '.')),
        'unitId': _unitId,
        if (item != null) ...{'status': item.status, 'expectedVersion': item.version},
      }, itemId: item?.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Chưa lưu được. Kiểm tra kết nối; nếu dữ liệu đã thay đổi, hãy mở lại mục để sửa.';
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initial == null ? 'Thêm sản phẩm / dịch vụ' : 'Sửa sản phẩm / dịch vụ',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Loại'),
                items: const [
                  DropdownMenuItem(value: 'PRODUCT', child: Text('Sản phẩm')),
                  DropdownMenuItem(value: 'SERVICE', child: Text('Dịch vụ')),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                        _kind = value!;
                      }),
              ),
              TextFormField(
                controller: _name,
                maxLength: 160,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Tên sản phẩm / dịch vụ'),
                validator: (value) => value == null || value.trim().isEmpty ? 'Nhập tên.' : null,
              ),
              TextFormField(
                controller: _description,
                maxLength: 4000,
                maxLines: 3,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Mô tả (không bắt buộc)'),
              ),
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                enabled: !_busy,
                decoration: const InputDecoration(
                  labelText: 'Giá tham khảo (₫, không bắt buộc)',
                  helperText: 'Để trống nếu cần trao đổi giá.',
                ),
                validator: (value) {
                  final text = value?.trim().replaceAll(',', '.') ?? '';
                  if (text.isEmpty) return null;
                  final amount = num.tryParse(text);
                  return amount == null ||
                          !amount.isFinite ||
                          amount < 0 ||
                          amount > 9999999999999999.99 ||
                          !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)
                      ? 'Giá không âm, tối đa 2 chữ số thập phân.'
                      : null;
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đơn vị tính (không bắt buộc)'),
                subtitle: Text(_unitName ?? 'Chưa chọn'),
                trailing: const Icon(Icons.expand_more),
                onTap: _busy
                    ? null
                    : () async {
                        final unit = await chooseMeasurementUnit(context, widget.repository);
                        if (mounted && unit != null) {
                          setState(() {
                            _unitId = unit.id;
                            _unitName = unit.name;
                          });
                        }
                      },
              ),
              if (_unitId != null)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _unitId = null;
                          _unitName = null;
                        }),
                  child: const Text('Bỏ đơn vị'),
                ),
              if (_error != null)
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Đang lưu…' : 'Lưu'),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class CompanyBusinessPosts extends StatefulWidget {
  const CompanyBusinessPosts({super.key, required this.companyId, this.tenantId});
  final String companyId;
  final String? tenantId;
  @override
  State<CompanyBusinessPosts> createState() => _CompanyBusinessPostsState();
}

class _CompanyBusinessPostsState extends State<CompanyBusinessPosts> {
  int _page = 1;
  late Future<CommunityPage<BusinessNeed>> _future = _load();
  Future<CommunityPage<BusinessNeed>> _load() {
    final repository = context.read<NetworkingRepository>();
    return widget.tenantId == null
        ? repository.myPosts(widget.companyId, _page)
        : repository.companyPosts(widget.tenantId!, widget.companyId, _page);
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bài mua / bán', style: Theme.of(context).textTheme.titleLarge),
          FutureBuilder<CommunityPage<BusinessNeed>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => setState(() {
                    _future = _load();
                  }),
                  child: const Text('Không tải được bài đăng. Thử lại'),
                );
              }
              final page = snapshot.requireData;
              return Column(
                children: [
                  if (page.items.isEmpty) const Text('Chưa có bài mua / bán.'),
                  for (final post in page.items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(post.title),
                      subtitle: Text(post.needType == 'BUY' ? 'Muốn mua' : 'Muốn bán'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        widget.tenantId == null
                            ? '$networkingMyPostsPath/${Uri.encodeComponent(post.businessNeedId)}'
                            : networkingNeedPath(post.businessNeedId),
                      ),
                    ),
                  if (page.totalCount > page.pageSize)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _page <= 1
                              ? null
                              : () => setState(() {
                                  _page--;
                                  _future = _load();
                                }),
                          child: const Text('Trước'),
                        ),
                        Text('Trang $_page'),
                        TextButton(
                          onPressed: _page * page.pageSize >= page.totalCount
                              ? null
                              : () => setState(() {
                                  _page++;
                                  _future = _load();
                                }),
                          child: const Text('Sau'),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class CompanyCatalogPage extends StatelessWidget {
  const CompanyCatalogPage({super.key, required this.companyId});
  final String companyId;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sản phẩm & dịch vụ')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CompanyCatalogSection(companyId: companyId, owner: true),
        CompanyBusinessPosts(companyId: companyId),
      ],
    ),
  );
}
