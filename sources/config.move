module aqua_lend::config {

    use sui::tx_context::{Self, TxContext};

    public struct GlobalConfig has key {
        id : UID,
        admin : address,
        paused : bool,
        protocol_fee_bps : u64
    }


    fun init(ctx: &mut TxContext) {


        let config = GlobalConfig {
            id: object::new(ctx),
            admin: tx_context::sender(ctx),
            paused: false,
            protocol_fee_bps: 100
        };

        transfer::share_object(config);
    }


    public fun check_admin(config: &GlobalConfig, sender: address) {
        assert!(sender == config.admin, 0);
    }

    public fun assert_not_paused(config: &GlobalConfig) {
        assert!(!config.paused, 0)
    }

    public fun assert_admin(config: &GlobalConfig, sender: address) {
        assert!(sender == config.admin, 0);
    }

    public fun pause(
        config: &mut GlobalConfig,
        ctx: &mut TxContext
    ) {
        assert_admin(config, tx_context::sender(ctx));
        config.paused == true;
    }

    public fun unpause(
        config: &mut GlobalConfig,
        ctx: &mut TxContext
    ) {
        assert_admin(config, tx_context::sender(ctx));
        config.paused == false;
    }
}