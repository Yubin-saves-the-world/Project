package com.asdf.board.be.global.exception;

import lombok.Getter;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;

@Getter
@RequiredArgsConstructor
public enum ErrorCode {

    VALIDATION_FAILED(HttpStatus.BAD_REQUEST, "입력값을 확인해 주세요."),
    TERMS_REQUIRED(HttpStatus.BAD_REQUEST, "필수 약관에 모두 동의해 주세요."),
    UNAUTHORIZED(HttpStatus.UNAUTHORIZED, "로그인이 필요해요."),
    INVALID_CREDENTIALS(HttpStatus.UNAUTHORIZED, "이메일 또는 비밀번호가 올바르지 않아요."),
    GOOGLE_LOGIN_FAILED(HttpStatus.UNAUTHORIZED, "구글 계정을 확인하지 못했어요. 다시 시도해 주세요."),
    KAKAO_LOGIN_FAILED(HttpStatus.UNAUTHORIZED, "카카오 계정을 확인하지 못했어요. 다시 시도해 주세요."),
    SOCIAL_LOGIN_UNAVAILABLE(HttpStatus.SERVICE_UNAVAILABLE, "지금은 이 방법으로 로그인할 수 없어요. 이메일로 로그인해 주세요."),
    ACCOUNT_INACTIVE(HttpStatus.FORBIDDEN, "이용할 수 없는 계정이에요. 고객센터로 문의해 주세요."),
    FORBIDDEN(HttpStatus.FORBIDDEN, "권한이 없어요."),
    CONSENT_REQUIRED(HttpStatus.FORBIDDEN, "사진·AI 분석 동의가 필요해요. 설정에서 동의하면 이어서 쓸 수 있어요."),
    ONBOARDING_REQUIRED(HttpStatus.FORBIDDEN, "먼저 신체정보를 입력해 주세요."),
    NOT_FOUND(HttpStatus.NOT_FOUND, "찾을 수 없어요."),
    DIET_NOT_FOUND(HttpStatus.NOT_FOUND, "해당 날짜의 식단이 없어요."),
    NO_ACTIVE_MISSION(HttpStatus.NOT_FOUND, "진행 중인 미션이 없어요."),
    EMAIL_NOT_VERIFIED(HttpStatus.BAD_REQUEST, "이메일 인증을 먼저 완료해 주세요."),
    EMAIL_CODE_INVALID(HttpStatus.BAD_REQUEST, "인증번호가 일치하지 않아요."),
    EMAIL_CODE_EXPIRED(HttpStatus.BAD_REQUEST, "인증번호가 만료됐어요. 다시 받아 주세요."),
    EMAIL_CODE_TOO_FREQUENT(HttpStatus.TOO_MANY_REQUESTS, "잠시 후에 다시 요청해 주세요."),
    EMAIL_CODE_LOCKED(HttpStatus.TOO_MANY_REQUESTS, "입력 횟수를 초과했어요. 인증번호를 다시 받아 주세요."),
    EMAIL_SEND_FAILED(HttpStatus.SERVICE_UNAVAILABLE, "인증 메일을 보내지 못했어요. 잠시 후 다시 시도해 주세요."),
    RESET_TOKEN_INVALID(HttpStatus.BAD_REQUEST, "비밀번호 재설정이 만료되었거나 올바르지 않아요. 처음부터 다시 진행해 주세요."),
    PROFILE_NOT_FOUND(HttpStatus.NOT_FOUND, "신체정보가 아직 없어요."),
    EMAIL_DUPLICATED(HttpStatus.CONFLICT, "이미 가입된 이메일이에요."),
    NICKNAME_DUPLICATED(HttpStatus.CONFLICT, "이미 사용 중인 닉네임이에요."),
    PROFILE_ALREADY_EXISTS(HttpStatus.CONFLICT, "이미 신체정보가 등록되어 있어요."),
    GOAL_NOT_FOUND(HttpStatus.NOT_FOUND, "등록된 목표 체형이 없어요."),
    POST_NOT_FOUND(HttpStatus.NOT_FOUND, "게시글을 찾을 수 없어요."),
    COMMENT_NOT_FOUND(HttpStatus.NOT_FOUND, "댓글을 찾을 수 없어요."),
    ALREADY_REPORTED(HttpStatus.CONFLICT, "이미 신고한 대상이에요."),
    ALREADY_BLOCKED(HttpStatus.CONFLICT, "이미 차단한 사용자예요."),
    ALLERGY_DUPLICATED(HttpStatus.CONFLICT, "이미 등록된 항목이에요."),
    ANALYSIS_NOT_READY(HttpStatus.CONFLICT, "분석이 완료된 뒤에 사용할 수 있어요."),
    ANALYSIS_IN_PROGRESS(HttpStatus.CONFLICT, "이미 분석이 진행 중이에요. 잠시 후 다시 확인해 주세요."),
    ANALYSIS_QUOTA_EXCEEDED(HttpStatus.TOO_MANY_REQUESTS, "오늘의 분석 횟수를 모두 사용했어요. 내일 다시 이용해 주세요."),
    PHOTO_IN_USE(HttpStatus.CONFLICT, "목표 체형을 분석하는 중인 사진이에요. 잠시 후 다시 시도해 주세요."),
    INVALID_IMAGE(HttpStatus.BAD_REQUEST, "JPG 또는 PNG 사진만 올릴 수 있어요."),
    WORKOUT_ALREADY_COMPLETED(HttpStatus.CONFLICT, "이미 끝난 운동 기록이에요."),
    CANNOT_REPORT_SELF(HttpStatus.BAD_REQUEST, "본인의 글이나 댓글은 신고할 수 없어요."),
    UNSUPPORTED_MEDIA_TYPE(HttpStatus.UNSUPPORTED_MEDIA_TYPE, "지원하지 않는 요청 형식이에요."),
    AI_UNAVAILABLE(HttpStatus.BAD_GATEWAY, "AI 코치가 지금 답변할 수 없어요. 잠시 후 다시 시도해 주세요."),
    INSUFFICIENT_GEMS(HttpStatus.CONFLICT, "무빗이 부족해요."),
    FREEZE_LIMIT(HttpStatus.CONFLICT, "연속 보호권은 최대 2개까지 가질 수 있어요."),
    FREEZE_NONE(HttpStatus.CONFLICT, "사용할 수 있는 연속 보호권이 없어요."),
    FREEZE_NOT_NEEDED(HttpStatus.CONFLICT, "지금은 연속 보호권을 쓸 일이 없어요. 어제 운동을 빠뜨려 연속 기록이 끊길 때만 쓸 수 있어요."),
    COUPON_UNAVAILABLE(HttpStatus.CONFLICT, "지금은 교환할 수 없는 쿠폰이에요."),
    COUPON_EXPIRED(HttpStatus.CONFLICT, "유효기간이 지난 쿠폰이에요."),
    COUPON_ALREADY_USED(HttpStatus.CONFLICT, "이미 사용한 쿠폰이에요."),
    INTERNAL_ERROR(HttpStatus.INTERNAL_SERVER_ERROR, "잠시 후 다시 시도해 주세요.");

    private final HttpStatus status;
    private final String message;
}
