import '../../../../ui/core/widgets/dialog_actions.dart';
import '../../../../ui/core/widgets/app_icon.dart';
import '../widgets/account_avatar.dart';
import '../../../../ui/core/widgets/edit_icon.dart';
import 'dart:typed_data';
import '../../data/profile_avatar_store.dart';
import 'profile_identity_page.dart';
import '../../../settings/presentation/account_settings_dependencies.dart';
import '../../../settings/presentation/account_settings_view_model.dart';
import '../../../settings/presentation/pages/account_settings_pages.dart';
import 'package:flutter/material.dart';
import '../../../../core/media/image_picker_service.dart';
import '../../../../ui/core/theme/app_colors.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../../ui/core/widgets/management_page.dart';
import '../../../auth/data/models/onboarding_progress.dart';
import '../../../photos/data/photo_repository.dart';
import '../../../photos/presentation/pages/photo_management_page.dart';
import '../../data/models/body_profile.dart';
import '../../data/profile_repository.dart';
import '../../../routines/data/routine_refresh_repository.dart';
import '../my_page_view_model.dart';
import 'profile_edit_page.dart';
import 'allergy_page.dart';
import '../../../inbody/presentation/inbody_page.dart';
import 'profile_history_page.dart';
import '../../../../core/network/api_client.dart';
import '../../../correction/presentation/correction_page.dart';
import '../../../diet/presentation/diet_page.dart';
import '../../../community/presentation/my_reports_page.dart';
import '../../../marketplace/presentation/partner_page.dart';
import '../../../workout/presentation/pages/workout_stats_page.dart';
import '../../../notifications/presentation/notification_settings_page.dart';

class MyPage extends StatefulWidget {
  const MyPage({
    super.key,
    required this.onboarding,
    required this.profileRepository,
    required this.photoRepository,
    required this.photoPicker,
    this.onProfileSaved,
    this.onOpenAnalysisHistory,
    this.onOpenGoal,
    this.onOpenExercises,
    this.onOpenRoutines,
    this.onLogout,
    this.routineRefreshRepository,
    this.accountSettings,
    this.onConsentRequired,
    this.onNicknameSave,
    this.avatarStore,
    this.avatarPicker,
    this.api,
  });
  final ApiClient? api;
  final Future<String> Function(String)? onNicknameSave;
  final ProfileAvatarStore? avatarStore;
  final ProfileAvatarPicker? avatarPicker;
  final AccountSettingsDependencies? accountSettings;
  final VoidCallback? onConsentRequired;
  final OnboardingProgress onboarding;
  final ProfileRepository profileRepository;
  final RoutineRefreshRepository? routineRefreshRepository;
  final PhotoRepository photoRepository;
  final PhotoPicker photoPicker;
  final ValueChanged<BodyProfile>? onProfileSaved;
  final VoidCallback? onLogout;
  final VoidCallback? onOpenAnalysisHistory;
  final VoidCallback? onOpenGoal;
  final VoidCallback? onOpenExercises;
  final VoidCallback? onOpenRoutines;
  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  Uint8List? _avatar;
  late final Future<void> _avatarReady;
  bool _identityOpening = false;
  String? _nickname, _avatarError;
  late final _avatars =
      widget.avatarStore ??
      (widget.onboarding.account?.storageOwner.isNotEmpty == true
          ? ProfileAvatarStore(widget.onboarding.account!.storageOwner)
          : null);
  @override
  void initState() {
    super.initState();
    _avatarReady = _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    try {
      final photo = await _avatars?.load();
      if (mounted) setState(() => _avatar = photo);
    } catch (_) {
      if (mounted) {
        setState(() => _avatarError = '프로필 사진을 불러오지 못했어요. 다시 선택해 주세요.');
      }
    }
  }

  Future<void> _identity() async {
    if (_identityOpening) return;
    _identityOpening = true;
    try {
      await _avatarReady;
      if (mounted) await _openIdentity();
    } finally {
      _identityOpening = false;
    }
  }

  Future<void> _openIdentity() async {
    final avatars = _avatars;
    if (avatars == null || model.regenerating) return;
    if (settings != null && (settings!.user == null || settings!.needsReload)) {
      await settings!.load();
    }
    if (!mounted) return;
    final name =
        settings?.user?.nickname ??
        _nickname ??
        widget.onboarding.account?.nickname ??
        '';
    final result = await Navigator.push<ProfileIdentityResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileIdentityPage(
          nickname: name,
          avatar: _avatar,
          store: avatars,
          picker: widget.avatarPicker ?? NativeProfileAvatarPicker(),
          localNickname: settings == null,
          rename: (value) async {
            final String saved;
            if (settings != null) {
              if (!await settings!.rename(value)) {
                throw StateError(
                  settings!.nicknameError ??
                      settings!.error ??
                      '계정 정보를 다시 확인해 주세요.',
                );
              }
              saved = settings!.user!.nickname;
            } else {
              if (widget.onNicknameSave == null) {
                throw StateError('닉네임 저장 기능을 연결해 주세요.');
              }
              saved = await widget.onNicknameSave!(value);
            }
            if (mounted) setState(() => _nickname = saved);
            return saved;
          },
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _avatar = result.avatar;
        _nickname = result.nickname;
        _avatarError = null;
      });
    }
  }

  late final settings = widget.accountSettings == null
      ? null
      : (AccountSettingsViewModel(widget.accountSettings!)..load());
  late final model = MyPageViewModel(
    widget.profileRepository,
    profile: widget.onboarding.profile,
    routines: widget.routineRefreshRepository,
  )..load();
  @override
  void dispose() {
    settings?.dispose();
    model.dispose();
    super.dispose();
  }

  Future<void> _edit() async {
    if (model.regenerating) return;
    final result = await Navigator.push<ProfileSaveResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileEditPage(repository: widget.profileRepository),
      ),
    );
    if (result == null || !mounted) return;
    model.apply(result);
    widget.onProfileSaved?.call(result.profile);
    if (result.routineRefreshRecommended) {
      final regenerate = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('맞춤 루틴을 새로 만들까요?'),
          content: const Text(
            '바뀐 신체정보와 가장 최근에 완료한 분석으로 추천 루틴을 다시 만들어요. 직접 만든 일정은 유지돼요.',
          ),
          actions: [
            DialogActions([
              DialogChoice(
                child: const Text('나중에'),
                onPressed: () => Navigator.pop(context, false),
              ),
              DialogChoice(
                child: const Text('새로 만들기'),
                onPressed: () => Navigator.pop(context, true),
                primary: true,
              ),
            ]),
          ],
        ),
      );
      if (regenerate == true && mounted) {
        final success = await model.regenerate();
        if (!mounted) return;
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('추천 루틴을 새로 만들었어요.'),
              action: widget.onOpenRoutines == null
                  ? null
                  : SnackBarAction(
                      label: '보기',
                      onPressed: widget.onOpenRoutines!,
                    ),
            ),
          );
        } else {
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              title: const Text('추천 루틴을 만들지 못했어요'),
              content: Text(model.error!),
              actions: [
                DialogActions([
                  DialogChoice(
                    child: const Text('확인'),
                    onPressed: () => Navigator.pop(context),
                    primary: true,
                  ),
                ]),
              ],
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('신체정보를 저장했어요.')));
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('로그아웃할까요?'),
        content: const Text('다시 로그인하면 기록은 그대로 남아 있어요.'),
        actions: [
          DialogActions([
            DialogChoice(
              child: const Text('취소'),
              onPressed: () => Navigator.pop(context, false),
            ),
            DialogChoice(
              child: const Text('로그아웃'),
              onPressed: () => Navigator.pop(context, true),
              primary: true,
            ),
          ]),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final logout = widget.onLogout;
      Navigator.pop(context);
      logout?.call();
    }
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  Widget _card(List<Widget> children) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            const Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: AppColors.border,
            ),
          children[i],
        ],
      ],
    ),
  );
  Widget _row(
    String title,
    String value,
    VoidCallback action, {
    IconData? icon,
  }) => InkWell(
    onTap: action,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          if (icon != null) ...[
            AppIcon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 10),
          ],
          Expanded(child: Text(title, style: ReferenceStyle.text(15, 22))),
          const SizedBox(width: 12),
          Flexible(
            fit: FlexFit.tight,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: ReferenceStyle.text(13, 20, color: AppColors.muted),
            ),
          ),
          const SizedBox(width: 4),
          const AppIcon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.muted,
          ),
        ],
      ),
    ),
  );
  String _number(double n) => n == n.roundToDouble() ? '${n.toInt()}' : '$n';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([model, ?settings]),
    builder: (context, _) {
      final account = widget.onboarding.account;
      final p = model.profile;
      return ManagementPage(
        title: '마이페이지',
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _card([
              InkWell(
                key: const Key('profile-identity'),
                onTap: _identity,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      ProfilePortrait(size: 52, bytes: _avatar),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              settings?.user?.nickname ??
                                  _nickname ??
                                  account?.nickname ??
                                  '내 정보',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ReferenceStyle.text(
                                18,
                                26,
                                weight: FontWeight.w500,
                              ),
                            ),
                            if (account != null && account.email.isNotEmpty)
                              Text(
                                account.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ReferenceStyle.text(
                                  12,
                                  19,
                                  color: AppColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const EditIcon(size: 18, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
            ]),
            if (_avatarError != null)
              Text(
                _avatarError!,
                style: ReferenceStyle.text(12, 18, color: AppColors.error),
              ),
            const SizedBox(height: 24),
            Text(
              '내 신체정보',
              style: ReferenceStyle.text(13, 20, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            if (model.loading || model.regenerating)
              const Padding(
                padding: EdgeInsets.all(12),
                child: LinearProgressIndicator(),
              ),
            if (model.error != null) ...[
              Text(
                model.error!,
                style: ReferenceStyle.text(13, 20, color: AppColors.error),
              ),
              TextButton(onPressed: model.load, child: const Text('다시 시도')),
            ],
            _card([
              _row(
                '신체정보',
                p == null
                    ? '입력하기'
                    : '${_number(p.heightCm)}cm · ${_number(p.weightKg)}kg · ${p.age}세',
                _edit,
              ),
              _row('운동 목적', p?.goalType.label ?? '입력하기', _edit),
              _row(
                '주 운동 횟수',
                p == null ? '입력하기' : '주 ${p.weeklyFrequency}회',
                _edit,
              ),
              _row('운동 기간', p?.experienceLevel.label ?? '입력하기', _edit),
              if (widget.api != null)
                _row(
                  '신체정보 기록',
                  '',
                  () => _open(ProfileHistoryPage(api: widget.api!)),
                  icon: Icons.history_rounded,
                ),
            ]),
            if (widget.api != null) ...[
              const SizedBox(height: 24),
              Text(
                '건강 관리',
                style: ReferenceStyle.text(13, 20, color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              _card([
                _row(
                  '인바디',
                  '',
                  () => _open(InbodyPage(api: widget.api!)),
                  icon: Icons.monitor_weight_outlined,
                ),
                _row(
                  '운동 통계',
                  '',
                  () => _open(WorkoutStatsPage(api: widget.api!)),
                  icon: Icons.insights_outlined,
                ),
                _row(
                  '교정 운동',
                  '',
                  () => _open(CorrectionPage(api: widget.api!)),
                  icon: Icons.self_improvement_outlined,
                ),
                _row(
                  '식단',
                  '',
                  () => _open(DietPage(api: widget.api!)),
                  icon: Icons.restaurant_outlined,
                ),
                _row(
                  '알레르기·못 먹는 음식',
                  '',
                  () => _open(AllergyPage(api: widget.api!)),
                  icon: Icons.no_food_outlined,
                ),
                _row(
                  '제휴 혜택',
                  '',
                  () => _open(PartnerPage(api: widget.api!)),
                  icon: Icons.local_offer_outlined,
                ),
              ]),
            ],
            const SizedBox(height: 24),
            Text(
              '계정',
              style: ReferenceStyle.text(13, 20, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            _card([
              if (widget.api != null)
                _row(
                  '알림 설정',
                  '',
                  () => _open(NotificationSettingsPage(api: widget.api!)),
                  icon: Icons.notifications_none_rounded,
                ),
              if (settings != null) ...[
                _row(
                  '내 계정 정보',
                  '',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AccountInfoPage(
                        dependencies: widget.accountSettings!,
                        model: settings,
                      ),
                    ),
                  ),
                  icon: Icons.manage_accounts_outlined,
                ),
                _row(
                  '사진·AI 동의 관리',
                  '',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PrivacySettingsPage(
                        dependencies: widget.accountSettings!,
                        model: settings,
                        photos: widget.photoRepository,
                        picker: widget.photoPicker,
                      ),
                    ),
                  ),
                  icon: Icons.privacy_tip_outlined,
                ),
                if (widget.api != null)
                  _row(
                    '내 신고 내역',
                    '',
                    () => _open(MyReportsPage(api: widget.api!)),
                    icon: Icons.flag_circle_outlined,
                  ),
                _row(
                  '회원 탈퇴',
                  '',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DeleteAccountPage(
                        dependencies: widget.accountSettings!,
                        model: settings,
                      ),
                    ),
                  ),
                  icon: Icons.person_remove_outlined,
                ),
              ],
              if (widget.onOpenRoutines != null)
                _row(
                  '추천 루틴',
                  '',
                  widget.onOpenRoutines!,
                  icon: Icons.calendar_view_week_outlined,
                ),
              if (widget.onOpenExercises != null)
                _row(
                  '운동 종목',
                  '',
                  widget.onOpenExercises!,
                  icon: Icons.fitness_center_outlined,
                ),
              if (widget.onOpenGoal != null)
                _row(
                  '목표 체형',
                  '',
                  widget.onOpenGoal!,
                  icon: Icons.flag_outlined,
                ),
              if (widget.onOpenAnalysisHistory != null)
                _row(
                  '분석 기록',
                  '',
                  widget.onOpenAnalysisHistory!,
                  icon: Icons.analytics_outlined,
                ),
              _row(
                '사진 데이터 관리',
                '',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PhotoManagementPage(
                      repository: widget.photoRepository,
                      picker: widget.photoPicker,
                      onConsentRequired: widget.onConsentRequired,
                    ),
                  ),
                ),
                icon: Icons.photo_library_outlined,
              ),
              if (widget.onLogout != null)
                _row('로그아웃', '', _logout, icon: Icons.logout_rounded),
            ]),
          ],
        ),
      );
    },
  );
}
