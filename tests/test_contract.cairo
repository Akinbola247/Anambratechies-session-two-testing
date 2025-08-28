use starknet::ContractAddress;
use snforge_std::{declare, ContractClassTrait, DeclareResultTrait, spy_events, EventSpyAssertionsTrait,
    EventSpyTrait, start_cheat_caller_address};

use vote::VoteTraitDispatcher;
use vote::VoteTraitDispatcherTrait;
use vote::Vote::{Event as VoteEvents, VoteCast, UnauthorizedAttempt};

//helper functions for voters 
fn voter_1()-> ContractAddress {
    starknet::contract_address_const::<'voter_1'>()
}
fn voter_2()-> ContractAddress {
    starknet::contract_address_const::<'voter_2'>()
}
fn voter_3()-> ContractAddress {
    starknet::contract_address_const::<'voter_3'>()
}
fn non_voter()-> ContractAddress {
    starknet::contract_address_const::<'non_voter'>()
}

fn deploy_voter_contract() -> (VoteTraitDispatcher, ContractAddress){
    //declares and deploys the contract
    let contract = declare("Vote").unwrap().contract_class();
    //compute constuctor argument 
    let constructor_calldata = array![voter_1().into(), voter_2().into(), voter_3().into()];
    //deploys the contract
    let (contract_address, _) = contract.deploy(@constructor_calldata).unwrap();
    //compute the dispatcher in order to interact with the contract.
    let dispatcher = VoteTraitDispatcher {contract_address};
    //return the dispatcher and the contract address in a tuple.
    (dispatcher, contract_address)
}

//Test 1 // verify if all constructor arguments are properly initialized.
#[test]
fn test_constructor_arguments_are_correctlyinitialized(){
    //deploy vote contract
    let (vote_contract, _ ) = deploy_voter_contract();
    //this checks the getvote status
    let (yes_vote, no_vote,yes_percentage, no_percentage) = vote_contract.get_vote_status();
    //asserts that all intial count is 0
    assert_eq!(yes_vote, 0);
    assert_eq!(no_vote, 0);
    assert_eq!(yes_percentage, 0);
    assert_eq!(no_percentage, 0);
    //asserts that registered user can vote
    assert_eq!(vote_contract.voter_can_vote(voter_1()), true);
    assert_eq!(vote_contract.is_voter_registered(voter_1()), true);
    //asserts that none users cannot vote
    assert_eq!(vote_contract.voter_can_vote(non_voter()), false);
    assert_eq!(vote_contract.is_voter_registered(non_voter()), false);
}

//Test 2 // verify that single yes vote works correctly & events is correctly emmitted
#[test]
fn test_single_yes_vote() {
    let (vote_contract, contract_address ) = deploy_voter_contract();
    //verify events
    let mut spy = spy_events();
    start_cheat_caller_address(contract_address, voter_1());
    vote_contract.vote(1);
    let (yes_vote, no_vote,yes_percentage, no_percentage) = vote_contract.get_vote_status();
    assert_eq!(yes_vote, 1);
    assert_eq!(yes_percentage, 100);
    let expected_event = VoteEvents::VoteCast(VoteCast {voter: voter_1(), vote: 1});
    spy.assert_emitted(@array![(contract_address, expected_event)]);
}   

//Test 3 //verify that single NO vote works correctly & events is correctly emmitted
 #[test]
 fn test_single_no_vote_works(){
    //deploy & declare
    let (vote_contract, contract_address ) = deploy_voter_contract();
    //verify events 
    let mut spy = spy_events();
    start_cheat_caller_address(contract_address, voter_2());
    vote_contract.vote(0);
    let (yes_vote, no_vote,yes_percentage, no_percentage) = vote_contract.get_vote_status();
    assert_eq!(no_vote, 1);
    assert_eq!(no_percentage, 100);
    let expected_event = VoteEvents::VoteCast(VoteCast {voter: voter_2(), vote: 0});
    spy.assert_emitted(@array![(contract_address, expected_event)]);
 }

//Test 4 // verify that non-voters cannot vote 
#[test]
#[should_panic(expected : "USER_NOT_REGISTERED")]
fn test_non_voters_cannot_vote(){
    let (vote_contract, contract_address ) = deploy_voter_contract();
    start_cheat_caller_address(contract_address, non_voter());
    vote_contract.vote(0);
}

//Test 5 verify that all voting processes works
#[test]
fn test_voting_process_works(){
    let (vote_contract, contract_address ) = deploy_voter_contract();
    //voter1 votes 
    start_cheat_caller_address(contract_address, voter_1());
    vote_contract.vote(1);
    //voter2 votes 
    start_cheat_caller_address(contract_address, voter_2());
    vote_contract.vote(0);
    // yes vote will be 1 
    let (yes_vote, no_vote,yes_percentage, no_percentage) = vote_contract.get_vote_status();
    assert_eq!(yes_vote, 1);
    //no vote will be 1 
    assert_eq!(no_vote, 1);
    // percentage of Yes vote and no vote is going to be 50% 50%.
    assert_eq!(yes_percentage, 50);
    assert_eq!(no_percentage, 50);
}

//test 6, verify unanimous vote
#[test]
fn test_unanimous_votes_of_two_voters(){
    let (vote_contract, contract_address ) = deploy_voter_contract();
    //voter1 votes 
    start_cheat_caller_address(contract_address, voter_1());
    vote_contract.vote(1);
    //voter2 votes 
    start_cheat_caller_address(contract_address, voter_2());
    vote_contract.vote(1);
    // yes vote will be 2 
    let (yes_vote, no_vote,yes_percentage, no_percentage) = vote_contract.get_vote_status();
    assert_eq!(yes_vote, 2);
    //no vote will be 0 
    assert_eq!(no_vote, 0);
    // percentage of Yes vote and no vote is going to be 50% 50%.
    assert_eq!(yes_percentage, 100);
    assert_eq!(no_percentage, 0);
}