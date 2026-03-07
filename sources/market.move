module aqua_lend::market {


    use sui:: coin::{Self, Coin};
    use sui::tx_context::{Self, TxContext};
    use sui::balance::{Self, Balance};
    use aqua_lend::config::{Self, GlobalConfig};
    use aqua_lend::position::{Self, Position};

    
    

    public struct Market<phantom T> has key, store {
        id: UID,
        total_deposits: Balance<T>,
        total_borrows: u128,
        collateral_factor: u64 
    }
    // collateral_factor number : 
    // 80% = 8000, 90% = 9000, 75% = 7500, 100& = 10000


    public fun create_market<T>(
        config: &GlobalConfig,
        collateral_factor: u64,
        ctx: &mut TxContext
    ) {
        config::check_admin(config, tx_context::sender(ctx));

        let market = Market<T> {
            id: object::new(ctx),
            total_deposits: balance::zero<T>(),
            total_borrows: 0,
            collateral_factor
        };

        transfer::share_object(market);
    }


    public fun get_collateral_factor<T>(market: &Market<T>) : u64{
        market.collateral_factor
    }
    

    public(package) fun add_deposits<T>(
        market: &mut Market<T>,
        balance: Balance<T>
    ) {
        balance::join(&mut market.total_deposits, balance);
    }

    public(package) fun add_borrow<T>(
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
        price: u64
    ): Balance<T> {
        let total_deposits = balance::value<T>(&market.total_deposits);
        assert!((total_deposits as u128) >= amount, 12);
        let borrowed_balance = balance::split<T>(&mut market.total_deposits, (amount as u64));
        let value = amount * (price as u128);
        position::increase_borrowed_value(position, value);
        market.total_borrows = market.total_borrows + amount;

        borrowed_balance
    }

    public(package) fun add_repay<T>(
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
        price: u64
    ) {
        let value = amount * (price as u128);
        position::decrease_borrowed_value(position, value);
        market.total_borrows = market.total_borrows - amount;
    }

    public(package) fun get_withdraw<T>(
        market: &mut Market<T>,
        position: &mut Position,
        amount: u128,
        price: u64
    ): Balance<T> {
        let total = balance::value(&market.total_deposits);
        assert!((total as u128) >= amount, 16);

        let value = amount * (price as u128);
        position::decrease_collateral_value(position, value);

        let withdraw_balance= balance::split<T>(&mut market.total_deposits, (amount as u64));
        withdraw_balance
    }
}