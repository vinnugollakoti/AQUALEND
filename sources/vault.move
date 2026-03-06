module aqua_lend::vault {

    use sui::coin::{Self, Coin};
    use sui::tx_context::{Self, TxContext};
    use sui::balance::{Self, Balance};
    use aqua_lend::config::{Self, GlobalConfig};
    use aqua_lend::position::{Self, Position};
    use aqua_lend::market::{Self, Market};

    public fun deposit<T>(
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

    public fun borrow<T> (
        config: &mut GlobalConfig,
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
        ctx: &mut TxContext
    ) {
        config::assert_not_paused(config);

        let collateral_value = position::get_collateral_value(position);
        let collateral_factor = market::get_collateral_factor(market);

        let max_borrow = position::get_max_borrow(collateral_value, collateral_factor);
        let borrowed_value = position::get_borrowed_value(position);

        assert!((amount + borrowed_value) <= max_borrow, 11);

        let borrowed_balance = market::add_borrow<T>(market, position, amount);
        
        let borrowed_coin = coin::from_balance<T>(borrowed_balance, ctx);
        
        transfer::public_transfer(borrowed_coin, tx_context::sender(ctx));
    }

    public fun repay<T> (
        config: &mut GlobalConfig,
        market: &mut Market<T>,
        position: &mut Position,
        coin: Coin<T>,
    ) {
        config::assert_not_paused(config);
        let borrowed_value = position::get_borrowed_value(position);

        let coin_value = coin::value<T>(&coin);

        assert!((coin_value as u128) <= borrowed_value, 13);
        let coin_balance = coin::into_balance<T>(coin);
        market::add_repay<T>(market, position, (coin_value as u128));
        market::add_deposits<T>(market, coin_balance);
    }

    public fun withdraw<T> (
        config: &mut GlobalConfig,
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
    ) {
        config::assert_not_paused(config);
        let deposited_amount= position::get_collateral_value(position);
        let borrowed_amount = position::get_borrowed_value(position);
        let max_withdraw = deposited_amount - borrowed_amount;
        assert!(max_withdraw <= amount, 14);


        
    }
}

// 1000 -> max borrow is 80%
// but the use took only 700 still remaining 100 to take
// how to get the value of that 100 