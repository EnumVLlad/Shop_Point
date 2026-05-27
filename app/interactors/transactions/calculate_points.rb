module Transactions
  class CalculatePoints < ApplicationInteractor
    validate :required_transaction_data_present
    validate :user_exists
    validate :amount_is_positive
    validate :redeemed_points_are_not_negative
    validate :redeemed_points_do_not_exceed_available_balance
    validate :redeemed_points_do_not_exceed_purchase_amount

    def call
      context.redeemed_points = redeemed_points
      context.eligible_amount = amount - redeemed_points
      context.cashback_rate = tier&.bonus_rate || 10
      context.points = (context.eligible_amount * context.cashback_rate / 100).floor
    end

    private

    def required_transaction_data_present
      errors.add(:base, "Missing transaction data") if %i[user amount].any? { |attribute| context.public_send(attribute).blank? }
    end

    def user_exists
      errors.add(:base, "User must exist") unless context.user.is_a?(User) && context.user.persisted?
    end

    def amount_is_positive
      errors.add(:base, "Amount must be greater than zero") unless amount.positive?
    end

    def redeemed_points_are_not_negative
      errors.add(:base, "Redeemed points cannot be negative") if redeemed_points.negative?
    end

    def redeemed_points_do_not_exceed_available_balance
      return unless context.user.is_a?(User)

      errors.add(:base, "Redeemed points cannot exceed available balance") if redeemed_points > context.user.points_balance
    end

    def redeemed_points_do_not_exceed_purchase_amount
      errors.add(:base, "Redeemed points cannot exceed purchase amount") if redeemed_points > amount
    end

    def amount
      BigDecimal(context.amount.to_s)
    rescue ArgumentError
      BigDecimal("0")
    end

    def redeemed_points
      BigDecimal(context.redeemed_points.to_s.presence || "0")
    rescue ArgumentError
      BigDecimal("-1")
    end

    def tier
      context.user.tier || Tier.current_for_points(context.user.tier_points)
    end
  end
end
