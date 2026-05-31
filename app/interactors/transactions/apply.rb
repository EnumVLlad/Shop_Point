module Transactions
  class Apply < Transactions::ApplicationInteractor
    expects :user, :amount, :order_number, :points, :eligible_amount

    validate :required_transaction_data_present

    def call
      ActiveRecord::Base.transaction do
        user.update!(
          points_balance: user.points_balance - context.redeemed_points.to_i + points,
          tier_points: user.tier_points + points
        )
        context.transaction = user.transactions.create!(transaction_attributes)
      end
      broadcast_dashboard_update
    rescue ActiveRecord::RecordInvalid => e
      context.fail!(error: e.record.errors.full_messages.to_sentence)
    end

    private

    def required_transaction_data_present
      errors.add(:base, "Missing transaction data") if [user, amount, order_number, points, eligible_amount].any?(&:blank?)
    end

    def broadcast_dashboard_update
      Turbo::StreamsChannel.broadcast_replace_to(
        [user, :dashboard],
        target: "dashboard_balance",
        partial: "dashboard/balance",
        locals: user.dashboard_snapshot
      )
      Turbo::StreamsChannel.broadcast_prepend_to(
        [user, :dashboard],
        target: "dashboard_transactions",
        partial: "dashboard/transaction",
        locals: { transaction: context.transaction }
      )
    end

    def transaction_attributes
      {
        title: "Order ##{context.order_number}",
        description: context.description.presence || "Transaction webhook processed",
        points: points,
        status: "Completed",
        source: "purchase",
        order_number: order_number,
        purchase_amount: amount,
        eligible_amount: eligible_amount,
        redeemed_points: context.redeemed_points.to_i
      }
    end
  end
end
