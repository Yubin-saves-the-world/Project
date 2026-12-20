import '../../../ui/core/widgets/compact_button.dart';
import '../../../ui/core/widgets/dialog_actions.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_contract.dart';
import '../../../ui/core/theme/app_colors.dart';
import '../../../ui/core/widgets/kkanyang_lines.dart';
import '../../../ui/core/widgets/mascot.dart';

class ShopCoupon {
  const ShopCoupon({
    required this.id,
    required this.partnerName,
    required this.title,
    required this.discountDesc,
    required this.validDays,
    required this.gemCost,
    required this.isDemo,
  });

  final int id;
  final String partnerName;
  final String title;
  final String discountDesc;
  final int validDays;
  final int gemCost;
  final bool isDemo;

  factory ShopCoupon.fromJson(Map<String, dynamic> j) => ShopCoupon(
    id: j['coupon_id'] as int,
    partnerName: j['partner_name'] as String,
    title: j['title'] as String,
    discountDesc: j['discount_desc'] as String,
    validDays: j['valid_days'] as int,
    gemCost: j['gem_cost'] as int,
    isDemo: j['is_demo'] as bool,
  );
}

class MyCoupon {
  const MyCoupon({
    required this.id,
    required this.partnerName,
    required this.title,
    required this.discountDesc,
    required this.status,
    required this.code,
    required this.validUntil,
    required this.isDemo,
  });

  final int id;
  final String partnerName;
  final String title;
  final String discountDesc;
  final String status;
  final String? code;
  final String validUntil;
  final bool isDemo;

  factory MyCoupon.fromJson(Map<String, dynamic> j) => MyCoupon(
    id: j['user_coupon_id'] as int,
    partnerName: j['partner_name'] as String,
    title: j['title'] as String,
    discountDesc: j['discount_desc'] as String,
    status: j['status'] as String,
    code: j['code'] as String?,
    validUntil: j['valid_until'] as String,
    isDemo: j['is_demo'] as bool,
  );
}

class ShopPage extends StatefulWidget {
  const ShopPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  final Map<int, String> _pendingKeys = {};
  List<ShopCoupon> _items = const [];
  List<MyCoupon> _mine = const [];
  int _balance = 0;
  int _freezeOwned = 0;
  int _freezePrice = 0;
  int _freezeMax = 0;
  String? _freezeKey;
  int? _stampId;
  bool _usedOnce = false;
  late KkanyangLine _shopLine;
  late KkanyangLine _mineLine;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shop = await widget.api.send('GET', ApiContract.shopCoupons);
      final mine = await widget.api.send('GET', ApiContract.myCoupons);
      var freeze = <String, dynamic>{};
      try {
        freeze = await widget.api.send('GET', ApiContract.shopFreeze) ?? {};
      } catch (_) {
        freeze = {};
      }
      if (!mounted) return;
      setState(() {
        _balance = shop!['balance'] as int;
        _items = [
          for (final e in shop['items'] as List)
            ShopCoupon.fromJson(Map<String, dynamic>.from(e as Map)),
        ];
        _mine = [
          for (final e in mine!['items'] as List)
            MyCoupon.fromJson(Map<String, dynamic>.from(e as Map)),
        ];
        _freezeOwned = (freeze['owned'] as int?) ?? 0;
        _freezePrice = (freeze['price'] as int?) ?? 0;
        _freezeMax = (freeze['max_held'] as int?) ?? 0;
        _shopLine = _pickShopLine();
        _mineLine = _pickMineLine();
        _loading = false;
      });
    } on ApiRequestError catch (e) {
      if (mounted) setState(() => _fail(e.failure.displayMessage));
    } on StateError catch (e) {
      if (mounted) setState(() => _fail(e.message));
    }
  }

  KkanyangLine _pickShopLine() {
    if (_items.isEmpty) return KkanyangLines.next('shopEmpty');
    final cheapest = _items.map((c) => c.gemCost).reduce(min);
    if (_balance >= cheapest) {
      return KkanyangLines.next('shopRich', values: {'balance': _balance});
    }
    return KkanyangLines.next('shopPoor', values: {'left': cheapest - _balance});
  }

  KkanyangLine _pickMineLine() {
    if (_mine.isEmpty) return KkanyangLines.next('couponsEmpty');
    final today = DateTime.now();
    final available = _mine.where((c) => c.status == 'available').toList();
    if (available.isEmpty) {
      return _mine.every((c) => c.status == 'expired')
          ? KkanyangLines.next('couponsExpired')
          : KkanyangLines.next('couponsUsed');
    }
    final soon = available.any((c) {
      final until = DateTime.tryParse(c.validUntil);
      return until != null && until.difference(DateTime(today.year, today.month, today.day)).inDays <= 3;
    });
    if (soon) return KkanyangLines.next('couponsSoon');
    if (_usedOnce) return KkanyangLines.next('couponsUsed');
    return KkanyangLines.next('couponsHas');
  }

  void _fail(String message) {
    _error = message;
    _loading = false;
  }

  String _newKey() {
    final r = Random.secure();
    final bytes = List<int>.generate(12, (_) => r.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _redeem(ShopCoupon coupon) async {
    if (_busy) return;
    final confirmLine = KkanyangLines.next('shopConfirm');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(coupon.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KkanyangSays(line: confirmLine, height: 84),
            const SizedBox(height: 8),
            Text('무빗 ${coupon.gemCost}개로 교환할까요?\n교환한 쿠폰은 환불되지 않아요.'),
          ],
        ),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(context, false),
            ),
            DialogChoice(
              child: const Text('교환'),
              onPressed: () => Navigator.pop(context, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final key = _pendingKeys.putIfAbsent(coupon.id, _newKey);
    try {
      await widget.api.send(
        'POST',
        ApiContract.redeemCoupon(coupon.id),
        headers: {'Idempotency-Key': key},
      );
      _pendingKeys.remove(coupon.id);
      if (!mounted) return;
      await showKkanyangCelebration(
        context,
        line: KkanyangLines.next('shopSuccess'),
        title: coupon.title,
      );
      if (!mounted) return;
      await _load();
    } on ApiRequestError catch (e) {
      _pendingKeys.remove(coupon.id);
      if (mounted) _toast(e.failure.displayMessage);
    } on StateError catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _buyFreeze() async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('연속 보호권'),
        content: Text(
          '무빗 $_freezePrice개로 구매할까요?\n운동을 하루 빠뜨려도 연속 기록이 이어져요. 구매한 보호권은 환불되지 않아요.',
        ),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(context, false),
            ),
            DialogChoice(
              child: const Text('구매하기'),
              onPressed: () => Navigator.pop(context, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final key = _freezeKey ??= _newKey();
    try {
      await widget.api.send(
        'POST',
        ApiContract.shopFreeze,
        headers: {'Idempotency-Key': key},
      );
      _freezeKey = null;
      if (!mounted) return;
      await showKkanyangCelebration(
        context,
        line: KkanyangLines.next('freezeBuy'),
        title: '연속 보호권',
        stamp: '구매 완료',
      );
      if (!mounted) return;
      await _load();
    } on ApiRequestError catch (e) {
      _freezeKey = null;
      if (mounted) _toast(e.failure.displayMessage);
    } on StateError catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useFreeze() async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('연속 보호권 사용'),
        content: const Text(
          '어제 운동을 빠뜨려 연속 기록이 끊길 때만 쓸 수 있어요.\n사용하면 어제가 보호되고, 되돌릴 수 없어요.',
        ),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(context, false),
            ),
            DialogChoice(
              child: const Text('사용하기'),
              onPressed: () => Navigator.pop(context, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.api.send('POST', ApiContract.useFreeze);
      if (!mounted) return;
      await showKkanyangCelebration(
        context,
        line: KkanyangLines.next('freezeUse'),
        title: '연속 보호권',
        stamp: '사용 완료',
      );
      if (!mounted) return;
      await _load();
    } on ApiRequestError catch (e) {
      if (mounted) _toast(e.failure.displayMessage);
    } on StateError catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _use(MyCoupon coupon) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(coupon.title),
        content: const Text('사용 처리하면 되돌릴 수 없어요. 매장에서 보여 줄 때 눌러 주세요.'),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(context, false),
            ),
            DialogChoice(
              child: const Text('사용 처리'),
              onPressed: () => Navigator.pop(context, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await widget.api.send('POST', ApiContract.useCoupon(coupon.id));
      if (!mounted) return;
      _usedOnce = true;
      _stampId = coupon.id;
      _toast('사용 처리했어요.');
    } on ApiRequestError catch (e) {
      if (mounted) _toast(e.failure.displayMessage);
    } on StateError catch (e) {
      if (mounted) _toast(e.message);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('상점'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '쿠폰 교환'),
              Tab(text: '내 쿠폰함'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorView(message: _error!, onRetry: _load)
            : TabBarView(children: [_shopTab(), _mineTab()]),
      ),
    );
  }

  Widget _shopTab() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BalanceCard(balance: _balance),
          const SizedBox(height: 8),
          const Text(
            '시연용 가상 쿠폰이에요. 실제 업체와 제휴한 쿠폰이 아니며, 무빗은 현금으로 바꿀 수 없어요.',
            style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 8),
          KkanyangSays(line: _shopLine, height: 72),
          const SizedBox(height: 16),
          if (_freezeMax > 0) ...[
            _FreezeCard(
              owned: _freezeOwned,
              max: _freezeMax,
              price: _freezePrice,
              enough: _balance >= _freezePrice,
              busy: _busy,
              onBuy: _buyFreeze,
            ),
          ],
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('지금 교환할 수 있는 쿠폰이 없어요.')),
            ),
          for (final c in _items)
            _ShopCard(
              coupon: c,
              enough: _balance >= c.gemCost,
              busy: _busy,
              onRedeem: () => _redeem(c),
            ),
        ],
      ),
    );
  }

  Widget _mineTab() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          KkanyangSays(line: _mineLine),
          const SizedBox(height: 8),
          if (_freezeOwned > 0)
            _OwnedFreezeCard(owned: _freezeOwned, busy: _busy, onUse: _useFreeze),
          if (_mine.isEmpty && _freezeOwned == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('아직 교환한 쿠폰이 없어요.')),
            ),
          for (final c in _mine)
            _MyCouponCard(
              coupon: c,
              stamp: c.id == _stampId,
              onUse: () => _use(c),
            ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const ItemImage(ItemIcon.coin, size: 40),
          const SizedBox(width: 12),
          const Text('내 무빗', style: TextStyle(fontSize: 14)),
          const Spacer(),
          Text(
            '$balance',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: balance == 0 ? AppColors.muted : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FreezeCard extends StatelessWidget {
  const _FreezeCard({
    required this.owned,
    required this.max,
    required this.price,
    required this.enough,
    required this.busy,
    required this.onBuy,
  });

  final int owned;
  final int max;
  final int price;
  final bool enough;
  final bool busy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final full = owned >= max;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const ItemImage(ItemIcon.shield, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '연속 보호권',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '운동을 하루 빠뜨려도 연속 기록이 이어져요. 사면 내 쿠폰함에 들어가고, 쓰고 싶을 때 직접 써요. 보유 $owned/$max',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const ItemImage(ItemIcon.coin, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      '$price',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    CompactButton(
                      full ? '보유 가득' : enough ? '보호권 구매' : '보유 무빗 부족',
                      key: const Key('buy-freeze'),
                      onPressed: enough && !full && !busy ? onBuy : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnedFreezeCard extends StatelessWidget {
  const _OwnedFreezeCard({required this.owned, required this.busy, required this.onUse});

  final int owned;
  final bool busy;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const ItemImage(ItemIcon.shield, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '연속 보호권 $owned개',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  '어제 운동을 빠뜨렸다면 눌러서 연속 기록을 지켜요.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CompactButton(
            '사용',
            key: const Key('use-freeze'),
            onPressed: busy ? null : onUse,
          ),
        ],
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({
    required this.coupon,
    required this.enough,
    required this.busy,
    required this.onRedeem,
  });

  final ShopCoupon coupon;
  final bool enough;
  final bool busy;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ItemImage(ItemIcon.coupon, size: 22),
              const SizedBox(width: 6),
              Text(
                coupon.partnerName,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (coupon.isDemo) ...[
                const SizedBox(width: 6),
                const _DemoTag(),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            coupon.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            coupon.discountDesc,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 4),
          Text(
            '교환 후 ${coupon.validDays}일 동안 사용할 수 있어요',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const ItemImage(ItemIcon.coin, size: 20),
              const SizedBox(width: 4),
              Text(
                '${coupon.gemCost}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const Spacer(),
              CompactButton(
                enough ? '교환' : '무빗 부족',
                onPressed: enough && !busy ? onRedeem : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MyCouponCard extends StatelessWidget {
  const _MyCouponCard({required this.coupon, required this.onUse, this.stamp = false});

  final MyCoupon coupon;
  final VoidCallback onUse;
  final bool stamp;

  @override
  Widget build(BuildContext context) {
    final available = coupon.status == 'available';
    final label = switch (coupon.status) {
      'used' => '사용 완료',
      'expired' => '기간 만료',
      _ => '사용 가능',
    };
    final used = coupon.status == 'used';
    return Opacity(
      opacity: available ? 1 : .6,
      child: Stack(
        children: [
          Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ItemImage(ItemIcon.coupon, size: 22),
                const SizedBox(width: 6),
                Text(
                  coupon.partnerName,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                if (coupon.isDemo) ...[
                  const SizedBox(width: 6),
                  const _DemoTag(),
                ],
                const Spacer(),
                Text(label, style: const TextStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              coupon.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              coupon.discountDesc,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            if (coupon.code != null)
              SelectableText(
                coupon.code!,
                style: const TextStyle(
                  fontSize: 18,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              '${coupon.validUntil}까지',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            if (available) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: CompactButton('사용 처리', onPressed: onUse, kind: CompactButtonKind.outline),
              ),
            ],
          ],
        ),
          ),
          if (used || stamp)
            Positioned(
              right: 14,
              top: 44,
              child: StampBadge(
                text: '사용 완료',
                color: const Color(0xFFCC493D),
                animate: stamp,
                fontSize: 18,
              ),
            ),
        ],
      ),
    );
  }
}

class _DemoTag extends StatelessWidget {
  const _DemoTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text('시연용', style: TextStyle(fontSize: 10, color: AppColors.muted)),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Kkanyang(29, height: 130),
          const SizedBox(height: 8),
          Text(message),
          const SizedBox(height: 12),
          CompactButton('다시 시도', onPressed: onRetry, kind: CompactButtonKind.outline),
        ],
      ),
    );
  }
}
