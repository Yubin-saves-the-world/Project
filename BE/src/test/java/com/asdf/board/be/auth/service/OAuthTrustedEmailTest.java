package com.asdf.board.be.auth.service;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class OAuthTrustedEmailTest {

    @Test
    void verifiedEmailIsNormalized() {
        assertThat(OAuthService.trustedEmail(" User@Example.COM ", true)).isEqualTo("user@example.com");
    }

    @Test
    void unverifiedEmailIsNeverUsedForLinking() {
        assertThat(OAuthService.trustedEmail("user@example.com", false)).isNull();
        assertThat(OAuthService.trustedEmail("user@example.com", null)).isNull();
    }

    @Test
    void missingEmailStaysEmpty() {
        assertThat(OAuthService.trustedEmail(null, true)).isNull();
        assertThat(OAuthService.trustedEmail("  ", true)).isNull();
    }
}
