module Transactions
  class CalculatePoints < Transactions::ApplicationInteractor
    expects :user, :amount

    validate :required_transaction_data_present
    validate :user_exists
    validate :amount_is_positive
    validate :redeemed_points_are_not_negative
    validate :redeemed_points_do_not_exceed_available_balance
    validate :redeemed_points_do_not_exceed_purchase_amount

    def call
      context.redeemed_points = redeemed_points
      context.eligible_amount = parsed_amount - redeemed_points
      context.cashback_rate = tier&.bonus_rate || 10
      context.points = (context.eligible_amount * context.cashback_rate / 100).floor
    end

    private

    def required_transaction_data_present
      errors.add(:base, "Missing transaction data") if [user, amount].any?(&:blank?)
    end

    def user_exists
      errors.add(:base, "User must exist") unless user.is_a?(User) && user.persisted?
    end

    def amount_is_positive
      errors.add(:base, "Amount must be greater than zero") unless parsed_amount.positive?
    end

    def redeemed_points_are_not_negative
      errors.add(:base, "Redeemed points cannot be negative") if redeemed_points.negative?
    end

    def redeemed_points_do_not_exceed_available_balance
      return unless user.is_a?(User)

      errors.add(:base, "Redeemed points cannot exceed available balance") if redeemed_points > user.points_balance
    end

    def redeemed_points_do_not_exceed_purchase_amount
      errors.add(:base, "Redeemed points cannot exceed purchase amount") if redeemed_points > parsed_amount
    end

    def parsed_amount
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
      user.tier || Tier.current_for_points(user.tier_points)
    end
  end
end
