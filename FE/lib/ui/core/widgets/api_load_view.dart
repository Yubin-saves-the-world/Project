import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../theme/app_colors.dart';
import 'design_reference_page.dart';

String apiErrorMessage(Object error) {
  if (error is ApiRequestError) return error.failure.displayMessage;
  if (error is StateError) return error.message;
  return '잠시 후 다시 시도해 주세요.';
}

class ApiLoadView<T> extends StatefulWidget {
  const ApiLoadView({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<ApiLoadView<T>> createState() => _ApiLoadViewState<T>();
}

class _ApiLoadViewState<T> extends State<ApiLoadView<T>> {
  T? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final data = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? '불러오지 못했어요.',
                textAlign: TextAlign.center,
                style: ReferenceStyle.text(14, 21, color: AppColors.error),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: _reload, child: const Text('다시 시도')),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: widget.builder(context, _data as T, _reload),
    );
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.soft,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Padding(
      padding: padding ?? EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0 && padding == null) const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.border),
            children[i],
          ],
        ],
      ),
    ),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(text, style: ReferenceStyle.text(13, 20, color: AppColors.muted)),
  );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: ReferenceStyle.text(14, 21, color: AppColors.muted),
    ),
  );
}
