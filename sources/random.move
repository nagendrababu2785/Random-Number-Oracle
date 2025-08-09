module nagi_addr::RandomOracle {
    use aptos_framework::signer;
    use aptos_framework::timestamp;
    use aptos_framework::account;
    use std::hash;
    use std::bcs;

    /// Struct representing the Random Number Oracle state
    struct Oracle has store, key {
        last_random: u64,        // Last generated random number
        request_count: u64,      // Total number of requests made
        seed: vector<u8>,        // Seed for randomness generation
    }

    /// Error codes
    const E_ORACLE_NOT_INITIALIZED: u64 = 1;
    const E_NOT_ORACLE_OWNER: u64 = 2;

    /// Function to initialize the oracle with initial seed
    public fun initialize_oracle(owner: &signer, initial_seed: vector<u8>) {
        let oracle = Oracle {
            last_random: 0,
            request_count: 0,
            seed: initial_seed,
        };
        move_to(owner, oracle);
    }

    /// Function to generate a verifiable random number
    public fun generate_random(
        requester: &signer, 
        oracle_address: address, 
        max_value: u64
    ): u64 acquires Oracle {
        assert!(exists<Oracle>(oracle_address), E_ORACLE_NOT_INITIALIZED);
        
        let oracle = borrow_global_mut<Oracle>(oracle_address);
        let requester_addr = signer::address_of(requester);
        
        // Create entropy from multiple sources
        let current_time = timestamp::now_microseconds();
        let entropy_data = bcs::to_bytes(&requester_addr);
        let time_data = bcs::to_bytes(&current_time);
        let count_data = bcs::to_bytes(&oracle.request_count);
        
        // Combine all entropy sources with the seed
        let combined_data = oracle.seed;
        std::vector::append(&mut combined_data, entropy_data);
        std::vector::append(&mut combined_data, time_data);
        std::vector::append(&mut combined_data, count_data);
        
        // Generate hash and convert to random number
        let hash_result = hash::sha3_256(combined_data);
        let random_bytes = std::vector::borrow(&hash_result, 0);
        let random_number = (*random_bytes as u64) % max_value;
        
        // Update oracle state
        oracle.last_random = random_number;
        oracle.request_count = oracle.request_count + 1;
        oracle.seed = hash_result;
        
        random_number
    }
}