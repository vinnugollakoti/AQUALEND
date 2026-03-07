module aqua_lend::position {

    use aqua_lend::config::{Self, GlobalConfig};
    use sui::tx_context::{Self, TxContext};

    public struct Position has key, store {
        id : UID,
        owner : address,
        collateral_value : u128,
        borrowed_value : u128
    }


    public fun create_position(
        config: &mut GlobalConfig,
        collateral_value: u128,
        ctx: &mut TxContext
    ): Position {

        config::assert_not_paused(config);

        let position = Position {
            id : object::new(ctx),
            owner : tx_context::sender(ctx),
            collateral_value,
            borrowed_value: 0
        };

        position
    }

    public(package) fun owner_check(position: &Position, ctx: &TxContext) {
        assert!(position.owner == tx_context::sender(ctx), 17);
    }

    public fun get_collateral_value(position: &Position) : u128 {
        position.collateral_value
    }

    public(package) fun increase_collateral_value(position: &mut Position, amount: u128) {
        position.collateral_value = position.collateral_value + amount;
    }

    public(package) fun decrease_collateral_value(position: &mut Position, amount: u128) {
        assert!(position.collateral_value >= amount, 20);
        position.collateral_value = position.collateral_value - amount;
    }

    public(package) fun increase_borrowed_value(position: &mut Position, amount: u128) {
        position.borrowed_value = position.borrowed_value + amount;
    }

    public(package) fun decrease_borrowed_value(position: &mut Position, amount: u128) {
        position.borrowed_value = position.borrowed_value - amount;
    }

    public(package) fun get_borrowed_value(position: &Position) : u128 {
        position.borrowed_value
    }

    public(package) fun get_max_borrow(collateral_value: u128, collateral_factor: u64) : u128 {
        let max_borrow = (collateral_value * (collateral_factor as u128)) / 10000;
        max_borrow
    }

}