package com.asdf.board.be.partner.entity;

import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;
import lombok.Builder;

@Entity
@Table(name = "coupons")
@Getter
@Setter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Coupon {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Setter(AccessLevel.NONE)
    @Column(name = "coupon_id")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "partner_id", nullable = false)
    private Partner partner;

    @Column(name = "title", nullable = false, length = 100)
    private String title;

    @Column(name = "discount_desc", nullable = false, length = 200)
    private String discountDesc;

    @JdbcTypeCode(SqlTypes.SMALLINT)
    @Column(name = "valid_days", nullable = false)
    private Integer validDays;

    @Column(name = "gem_cost", nullable = false)
    private int gemCost;

    @Column(name = "is_demo", nullable = false)
    private boolean demo = true;

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Builder
    private Coupon(Partner partner, String title, String discountDesc, Integer validDays, Integer gemCost, Boolean demo, Boolean active) {
        this.gemCost = gemCost != null ? gemCost : 0;
        this.demo = demo == null || demo;
        this.active = active == null || active;
        this.partner = partner;
        this.title = title;
        this.discountDesc = discountDesc;
        this.validDays = validDays;
    }
}
