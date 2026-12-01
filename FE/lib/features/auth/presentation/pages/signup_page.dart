import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../app/onboarding/onboarding_view_model.dart';
import '../../../../core/validation/email_typo.dart';
import '../../../../core/validation/input_validators.dart';
import '../../../../ui/core/widgets/design_reference_page.dart';
import '../widgets/auth_support_actions.dart';
import '../widgets/verification_sent_dialog.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key, required this.model});
  final OnboardingViewModel model;
  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _form = GlobalKey<FormState>();
  final _codeField = GlobalKey<FormFieldState<String>>();
  late final TextEditingController _nickname, _email, _code, _password;
  bool _submitted = false;
  Timer? _countdown;
  String? get _timeLeft {
    final duration = model.emailVerification.remaining;
    if (duration == null) return null;
    final seconds = (duration.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  OnboardingViewModel get model => widget.model;
  @override
  void initState() {
    super.initState();
    _nickname = TextEditingController(text: model.nickname);
    _email = TextEditingController(text: model.email);
    _code = TextEditingController(text: model.verificationCode);
    _password = TextEditingController(text: model.password);
    if (model.emailVerification.remaining != null) _startCountdown();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    for (final c in [_nickname, _email, _code, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _countdown?.cancel();
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if ((model.emailVerification.remaining == null ||
              model.emailVerification.remaining == Duration.zero) &&
          model.emailVerification.retryAfter(_email.text) == Duration.zero) {
        _countdown?.cancel();
      }
    });
  }

  Future<void> _issue() async {
    model.email = _email.text;
    if (InputValidators.email(model.email) != null) {
      _form.currentState!.validate();
      return;
    }
    if (!await model.sendVerification() || !mounted) return;
    _code.clear();
    _startCountdown();
    setState(() {});
    showVerificationSentDialog(context, email: model.email);
  }

  void _applySuggestion(String suggestion) {
    _email.value = TextEditingValue(
      text: suggestion,
      selection: TextSelection.collapsed(offset: suggestion.length),
    );
    if (model.email.trim().toLowerCase() != suggestion) {
      model.resetEmailVerification();
      _code.clear();
      _countdown?.cancel();
    }
    model.email = suggestion;
    model.clearFieldError('email');
    setState(() {});
  }

  Widget _emailSuggestion() {
    final suggestion = EmailTypo.suggest(_email.text);
    if (suggestion == null) return const SizedBox.shrink();
    return Padding(
      key: const Key('signup-email-suggestion'),
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '혹시 $suggestion 인가요?',
              style: ReferenceStyle.text(13, 20, color: ReferenceStyle.muted),
            ),
          ),
          TextButton(
            key: const Key('signup-email-suggestion-apply'),
            onPressed: model.busy ? null : () => _applySuggestion(suggestion),
            child: const Text('바꾸기'),
          ),
        ],
      ),
    );
  }

  bool get _accountReady =>
      model.progress.account != null && model.progress.signedIn;

  Future<void> _confirmCode() async {
    if (model.busy) return;
    FocusScope.of(context).unfocus();
    model.email = _email.text;
    model.verificationCode = _code.text;
    final result = await model.verifyEmailCode(_email.text, _code.text);
    if (!mounted) return;
    setState(() {});
    if (result != null) _codeField.currentState?.validate();
  }

  Future<void> _submit() async {
    if (model.busy) return;
    FocusScope.of(context).unfocus();
    model.nickname = _nickname.text;
    model.email = _email.text;
    model.password = _password.text;
    model.verificationCode = _code.text;
    if (!_accountReady && !model.emailVerified) {
      model.verificationError = model.emailVerification.remaining == null
          ? '이메일로 인증번호를 받아 확인해 주세요.'
          : '인증번호를 입력하고 확인을 눌러 주세요.';
    }
    setState(() => _submitted = true);
    if (!_form.currentState!.validate()) return;
    final accepted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '필수 약관 동의',
                    style: ReferenceStyle.text(20, 28, weight: FontWeight.w500),
                  ),
                  CheckboxListTile(
                    title: const Text('전체 동의'),
                    value:
                        model.termsAgreed &&
                        model.privacyAgreed &&
                        model.bodyPhotoAgreed &&
                        model.aiProcessingAgreed,
                    onChanged: (v) {
                      model.updateConsent(
                        terms: v,
                        privacy: v,
                        photo: v,
                        ai: v,
                      );
                      refresh(() {});
                    },
                  ),
                  for (final item in [
                    (
                      '서비스 이용약관 동의 (필수)',
                      model.termsAgreed,
                      (bool v) => model.updateConsent(terms: v),
                    ),
                    (
                      '개인정보 수집·이용 동의 (필수)',
                      model.privacyAgreed,
                      (bool v) => model.updateConsent(privacy: v),
                    ),
                    (
                      '신체 사진 수집·이용 동의 (필수)',
                      model.bodyPhotoAgreed,
                      (bool v) => model.updateConsent(photo: v),
                    ),
                    (
                      'AI 분석 처리 동의 (필수)',
                      model.aiProcessingAgreed,
                      (bool v) => model.updateConsent(ai: v),
                    ),
                  ])
                    CheckboxListTile(
                      title: Text(item.$1),
                      value: item.$2,
                      onChanged: (v) {
                        item.$3(v!);
                        refresh(() {});
                      },
                    ),
                  ReferenceButton(
                    '동의하고 계속',
                    onPressed:
                        model.termsAgreed &&
                            model.privacyAgreed &&
                            model.bodyPhotoAgreed &&
                            model.aiProcessingAgreed
                        ? () => Navigator.pop(context, true)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (accepted == true && mounted) await model.submitAccount();
  }

  @override
  Widget build(BuildContext context) => ReferencePage(
    backAsset: 'figma-655_768.svg',
    onBack: model.busy ? null : model.openLogin,
    builder: (context, width, height) => SizedBox(
      width: width,
      child: Form(
        key: _form,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 96),
              const ReferenceTitle('회원가입', sourceX: 151, sourceWidth: 102),
              const SizedBox(height: 38),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ReferenceField(
                      signup: true,
                      key: const Key('signup-nickname'),
                      label: '닉네임',
                      controller: _nickname,
                      errorText: model.fieldErrors['nickname'],
                      hint: '닉네임을 입력하세요.',
                      validator: (value) =>
                          InputValidators.nickname(value) ??
                          model.fieldErrors['nickname'],
                      onChanged: (v) {
                        model.nickname = v;
                        model.clearFieldError('nickname');
                      },
                      enabled: !model.busy,
                    ),
                    const SizedBox(height: 18),
                    ReferenceField(
                      signup: true,
                      key: const Key('signup-email'),
                      label: '이메일',
                      labelTrailing: _timeLeft == null
                          ? null
                          : Text(
                              _timeLeft!,
                              style: ReferenceStyle.text(
                                14,
                                21,
                                color: ReferenceStyle.blue,
                              ),
                            ),
                      controller: _email,
                      errorText: model.fieldErrors['email'],
                      hint: 'name@example.com',
                      validator: (value) =>
                          InputValidators.email(value) ??
                          model.fieldErrors['email'],
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username, AutofillHints.email],
                      onChanged: (v) {
                        if (model.email.trim().toLowerCase() !=
                            v.trim().toLowerCase()) {
                          model.resetEmailVerification();
                          _code.clear();
                          _countdown?.cancel();
                        }
                        model.email = v;
                        model.clearFieldError('email');
                        if (model.emailVerification.retryAfter(v) !=
                            Duration.zero) {
                          _startCountdown();
                        }
                        setState(() {});
                      },
                      enabled: !model.busy,
                      suffix: TextButton(
                        key: const Key('signup-email-send'),
                        onPressed:
                            model.busy ||
                                model.emailVerification.retryAfter(
                                      _email.text,
                                    ) !=
                                    Duration.zero
                            ? null
                            : _issue,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                        child: Text(
                          model.emailVerification.retryAfter(_email.text) ==
                                  Duration.zero
                              ? '인증번호 받기'
                              : '${(model.emailVerification.retryAfter(_email.text).inMilliseconds / 1000).ceil()}초 후 재요청',
                          style: ReferenceStyle.text(
                            14,
                            21,
                            color: ReferenceStyle.blue,
                          ),
                        ),
                      ),
                    ),
                    _emailSuggestion(),
                    const SizedBox(height: 18),
                    ReferenceField(
                      signup: true,
                      key: const Key('signup-code'),
                      fieldKey: _codeField,
                      label: '인증번호',
                      labelTrailing: model.emailVerified
                          ? Text(
                              '인증 완료',
                              key: const Key('signup-code-verified'),
                              style: ReferenceStyle.text(
                                14,
                                21,
                                color: ReferenceStyle.blue,
                              ),
                            )
                          : null,
                      controller: _code,
                      hint: '인증번호 6자리를 입력하세요.',
                      keyboardType: TextInputType.number,
                      validator: (v) => _accountReady || model.emailVerified
                          ? null
                          : model.verificationError ??
                                (!RegExp(r'^\d{6}$').hasMatch(v ?? '')
                                    ? '인증번호 6자리를 입력해 주세요.'
                                    : null),
                      onChanged: (v) {
                        model.verificationCode = v;
                        model.verificationError = null;
                      },
                      enabled: !model.busy && !model.emailVerified,
                      action: TextInputAction.done,
                      onSubmitted: (_) => _confirmCode(),
                      suffix: model.emailVerified
                          ? null
                          : TextButton(
                              key: const Key('signup-code-confirm'),
                              onPressed:
                                  model.busy ||
                                      model.emailVerification.remaining == null
                                  ? null
                                  : _confirmCode,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                              ),
                              child: Text(
                                '확인',
                                style: ReferenceStyle.text(
                                  14,
                                  21,
                                  color:
                                      model.busy ||
                                          model.emailVerification.remaining ==
                                              null
                                      ? ReferenceStyle.muted
                                      : ReferenceStyle.blue,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 18),
                    ReferenceField(
                      signup: true,
                      key: const Key('signup-password'),
                      label: '비밀번호',
                      controller: _password,
                      errorText: model.fieldErrors['password'],
                      hint: '8자 이상 입력하세요.',
                      obscure: true,
                      validator: (value) =>
                          InputValidators.password(value) ??
                          model.fieldErrors['password'],
                      onChanged: (v) {
                        model.password = v;
                        model.clearFieldError('password');
                      },
                      enabled: !model.busy,
                      action: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      autofillHints: const [AutofillHints.newPassword],
                    ),
                    const SizedBox(height: 18),
                    if (model.error != null &&
                        model.error != model.verificationError &&
                        !model.fieldErrors.containsValue(model.error))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          model.error!,
                          style: ReferenceStyle.text(12, 18, color: Colors.red),
                        ),
                      ),
                    ReferenceButton('다음', onPressed: _submit, busy: model.busy),
                    const SizedBox(height: 23),
                    AuthSocialButtons(
                      signup: true,
                      enabled: !model.busy,
                      onGoogle: (idToken) => model.loginWithGoogleIdToken(idToken),
                      onKakao: (accessToken) => model.loginWithKakaoAccessToken(accessToken),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 62),
            ],
          ),
        ),
      ),
    ),
  );
}
