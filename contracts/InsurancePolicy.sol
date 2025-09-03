// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract InsurancePolicy {
    uint256 public nextPolicyId;

    struct Policy {
        uint256 policyId;
        address holder;
        uint256 premiumAmount;
        uint256 coverageAmount;
        uint256 startTimestamp;
        uint256 endTimestamp;
        uint256 paidUntil;
        uint256 paymentInterval;
        uint16 maxClaims;
        uint16 claimsMade;
        bytes32 insuranceType;
        bytes32 region;
        bool active;
    }

    mapping(uint256 => Policy) public policies;

    event PolicyCreated(uint256 indexed policyId, address indexed holder);
    event PremiumPaid(uint256 indexed policyId, uint256 amount, uint256 paidUntil);
    event PolicyCancelled(uint256 indexed policyId);

    /// @notice Create a new insurance policy
    function createPolicy(
        uint256 _premiumAmount,
        uint256 _coverageAmount,
        uint256 _duration,
        uint256 _paymentInterval,
        uint16 _maxClaims,
        bytes32 _insuranceType,
        bytes32 _region
    ) external payable {
        require(msg.value == _premiumAmount, "Initial premium required");
        require(_duration >= _paymentInterval, "Duration must cover at least one interval");

        uint256 pid = nextPolicyId++;
        policies[pid] = Policy({
            policyId: pid,
            holder: msg.sender,
            premiumAmount: _premiumAmount,
            coverageAmount: _coverageAmount,
            startTimestamp: block.timestamp,
            endTimestamp: block.timestamp + _duration,
            paidUntil: block.timestamp + _paymentInterval,
            paymentInterval: _paymentInterval,
            maxClaims: _maxClaims,
            claimsMade: 0,
            insuranceType: _insuranceType,
            region: _region,
            active: true
        });

        emit PolicyCreated(pid, msg.sender);
    }

    /// @notice Pay the next premium for a policy
    function payPremium(uint256 _policyId) external payable {
        Policy storage p = policies[_policyId];
        require(p.active, "Policy inactive");
        require(msg.sender == p.holder, "Not policy holder");
        require(msg.value == p.premiumAmount, "Incorrect premium");
        require(block.timestamp <= p.paidUntil, "Payment overdue");

        p.paidUntil += p.paymentInterval;
        emit PremiumPaid(_policyId, msg.value, p.paidUntil);
    }

    /// @notice Cancel an active policy
    function cancelPolicy(uint256 _policyId) external {
        Policy storage p = policies[_policyId];
        require(p.active, "Already inactive");
        require(msg.sender == p.holder, "Not policy holder");

        p.active = false;
        emit PolicyCancelled(_policyId);
    }

    /// @notice Internal check to expire policies automatically
    function expirePolicy(uint256 _policyId) external {
        Policy storage p = policies[_policyId];
        if (p.active && block.timestamp > p.endTimestamp) {
            p.active = false;
            emit PolicyCancelled(_policyId);
        }
    }

    /// @notice Get full policy details
    function getPolicyDetails(uint256 _policyId)
        external
        view
        returns (
            uint256 policyId,
            address holder,
            uint256 premiumAmount,
            uint256 coverageAmount,
            uint256 startTimestamp,
            uint256 endTimestamp,
            uint256 paidUntil,
            uint256 paymentInterval,
            uint16 maxClaims,
            uint16 claimsMade,
            bytes32 insuranceType,
            bytes32 region,
            bool active
        )
    {
        Policy storage p = policies[_policyId];
        return (
            p.policyId,
            p.holder,
            p.premiumAmount,
            p.coverageAmount,
            p.startTimestamp,
            p.endTimestamp,
            p.paidUntil,
            p.paymentInterval,
            p.maxClaims,
            p.claimsMade,
            p.insuranceType,
            p.region,
            p.active
        );
    }

    /// @notice Receive function to accept Ether
    receive() external payable {}
    fallback() external payable {}
}
