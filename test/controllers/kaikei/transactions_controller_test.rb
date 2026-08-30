require "test_helper"

class Kaikei::TransactionsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in users(:alice) }

  # test "index shows current user's transactions" do
  #   get kaikei_transactions_path
  #   assert_response :success
  # end

  test "create with mismatched type/category is rejected" do
    assert_no_difference -> { users(:alice).kaikei_transactions.count } do
      post kaikei_transactions_path, params: {
        kaikei_transaction: {
          date: Date.current, amount: 100, type: "income",
          category_id: kaikei_categories(:alice_food).id
        }
      }
    end
    assert_response :unprocessable_entity
  end

  test "create with valid params succeeds" do
    assert_difference -> { users(:alice).kaikei_transactions.count }, 1 do
      post kaikei_transactions_path, params: {
        kaikei_transaction: {
          date: Date.current, amount: 500, type: "expense",
          category_id: kaikei_categories(:alice_food).id
        }
      }
    end
    assert_redirected_to kaikei_dashboard_path
  end

  test "create via turbo stream stays on the form and resets fields except date and type" do
    date = Date.new(2026, 8, 30)

    assert_difference -> { users(:alice).kaikei_transactions.count }, 1 do
      post kaikei_transactions_path, params: {
        kaikei_transaction: {
          date: date,
          amount: 500,
          type: "expense",
          category_id: kaikei_categories(:alice_food).id,
          client_name: "テスト取引先",
          memo: "連続登録テスト"
        }
      }, as: :turbo_stream
    end

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_match 'action="replace" target="transaction_form"', response.body
    assert_match 'action="append" target="kaikei_toasts"', response.body
    assert_match "取引を登録しました", response.body
    assert_match %(value="#{date}"), response.body
    assert_match %(value="expense"), response.body
    assert_no_match "テスト取引先", response.body
    assert_no_match "連続登録テスト", response.body
    assert_no_match %(value="500"), response.body
  end

  test "invalid turbo stream create replaces the form with errors and keeps input" do
    post kaikei_transactions_path, params: {
      kaikei_transaction: {
        date: Date.current,
        amount: 100,
        type: "income",
        category_id: kaikei_categories(:alice_food).id,
        client_name: "入力保持"
      }
    }, as: :turbo_stream

    assert_response :unprocessable_entity
    assert_match 'action="replace" target="transaction_form"', response.body
    assert_match "入力保持", response.body
    assert_no_match 'action="append" target="kaikei_toasts"', response.body
  end

  test "cannot destroy another user's transaction" do
    transaction = kaikei_transactions(:alice_lunch)
    transaction.update_column(:user_id, users(:bob).id)

    delete kaikei_transaction_path(transaction)

    assert_response :not_found
  end
end
