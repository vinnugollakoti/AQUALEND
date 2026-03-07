module aqua_lend::vault {

    use sui::coin::{Self, Coin};
    use sui::tx_context::{Self, TxContext};
    use sui::balance::{Self, Balance};
    use aqua_lend::config::{Self, GlobalConfig};
    use aqua_lend::position::{Self, Position};
    use aqua_lend::market::{Self, Market};

    #[allow(lint(self_transfer))]
    public fun new_deposit<T>(
        config: &mut GlobalConfig,
        coin: Coin<T>,
        price: u64,
        market: &mut Market<T>,
        ctx: &mut TxContext
    ) {
        config::assert_not_paused(config);
        let balance = coin::into_balance(coin);

        let amount = balance::value(&balance);
        let collateral_value = amount * price;

        assert!(amount > 0, 10);

        let position = position::create_position(config, (collateral_value as u128), ctx);

        market::add_deposits<T>(market, balance);

        transfer::public_transfer(position, tx_context::sender(ctx));
    }



    #[allow(lint(self_transfer))]
    public fun borrow<T> (
        config: &mut GlobalConfig,
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
        price: u64,
        ctx: &mut TxContext
    ) {
        config::assert_not_paused(config);

        let collateral_value = position::get_collateral_value(position);
        let collateral_factor = market::get_collateral_factor(market);

        let max_borrow = position::get_max_borrow(collateral_value, collateral_factor);
        let borrowed_value = position::get_borrowed_value(position);

        assert!((amount + borrowed_value) <= max_borrow, 11);

        let borrowed_balance = market::add_borrow<T>(market, position, amount, price);
        
        let borrowed_coin = coin::from_balance<T>(borrowed_balance, ctx);
        
        transfer::public_transfer(borrowed_coin, tx_context::sender(ctx));
    }

    public fun repay<T> (
        config: &mut GlobalConfig,
        market: &mut Market<T>,
        position: &mut Position,
        coin: Coin<T>,
        price: u64
    ) {
        config::assert_not_paused(config);
        let borrowed_value = position::get_borrowed_value(position);

        let coin_value = coin::value<T>(&coin);

        assert!((coin_value as u128) <= borrowed_value, 13);
        let coin_balance = coin::into_balance<T>(coin);
        market::add_repay<T>(market, position, (coin_value as u128), price);
        market::add_deposits<T>(market, coin_balance);
    }

    #[allow(lint(self_transfer))]
    public fun withdraw<T> (
        config: &mut GlobalConfig,
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
        price: u64,
        ctx: &mut TxContext
    ) {
        config::assert_not_paused(config);
        let borrowed_amount = position::get_borrowed_value(position);
        let collateral_value = position::get_collateral_value(position);
        let collateral_factor = market::get_collateral_factor(market);

        let required_collateral = (borrowed_amount * 10000) - (collateral_factor as u128);
        let max_withdraw = collateral_value - required_collateral;

        assert!(max_withdraw <= amount, 14); // user is trying to withdraw more than collateral

        let withdraw_balance = market::get_withdraw<T>(market, position, amount, price);
        let withdraw_coin = coin::from_balance<T>(withdraw_balance, ctx);
        transfer::public_transfer(withdraw_coin, tx_context::sender(ctx));
    }
}

// remove the deposts from the collateral_value
// remove the deposits from the market total_deposits