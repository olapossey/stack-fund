# Stack Fund

A simple decentralized crowdfunding smart contract suite for the Stacks blockchain.

Features
- Create campaigns with goal and deadline
- Fund campaigns as a backer
- Claim funds by creator when goal is reached
- Refund backers if deadline passes and goal not met
- Simple read-only getters for campaigns and backers

Getting started

Prerequisites
- Node.js (16+)
- Clarinet (for local Stacks testing)
- @stacks/cli or equivalent (optional, for deploying to testnet/mainnet)

Install
1. Install dependencies
   npm install

Build & validate
- Run contract checks:
  clarinet check
- Run unit tests:
  clarinet test

Contract location
- contracts/stack-fund.clar

Primary contract functions
- create-campaign(title, description, goal, duration)
- fund(campaign-id, amount)
- claim-funds(campaign-id)
- refund(campaign-id)
- get-campaign(campaign-id) [read-only]
- get-backer(campaign-id, backer) [read-only]
- get-campaign-count [read-only]
- contract-balance [read-only]


License
- MIT
