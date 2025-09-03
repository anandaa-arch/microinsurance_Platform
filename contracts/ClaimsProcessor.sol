// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./InsurancePolicy.sol";
import "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
// import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract ClaimsProcessor is Ownable, ReentrancyGuard {
    

    InsurancePolicy public policyContract;
    AggregatorV3Interface public dataFeed;
    
    uint256 public nextClaimId;
    uint256 public totalClaimsProcessed;
    uint256 public totalPayoutsIssued;
    
    struct Claim {
        uint256 claimId;
        uint256 policyId;
        address claimant;
        uint256 claimAmount;
        uint256 timestamp;
        string evidenceURI;
        ClaimStatus status;
        bool payoutInitiated;
    }
    
    enum ClaimStatus {
        PENDING,
        UNDER_REVIEW,
        APPROVED,
        REJECTED,
        PAID
    }
    
    mapping(uint256 => Claim) public claims;
    mapping(address => uint256[]) public userClaims;
    mapping(uint256 => bool) public processedPayouts;
    
    event ClaimSubmitted(uint256 indexed claimId, uint256 indexed policyId, address indexed claimant, uint256 amount);
    event ClaimReviewed(uint256 indexed claimId, bool approved, string reason);
    event ClaimPayout(uint256 indexed claimId, address indexed claimant, uint256 amount);
    event ParametricTrigger(uint256 indexed policyId, string triggerType, int256 value);

    constructor(address _policyContract, address _dataFeed)  {
        policyContract = InsurancePolicy(payable(_policyContract));
        dataFeed = AggregatorV3Interface(_dataFeed);
    }

    /// @notice Submit a new claim against a policy
    function submitClaim(
        uint256 _policyId,
        uint256 _claimAmount,
        string calldata _evidenceURI
    ) public {
        // Get policy details - using correct tuple unpacking based on your InsurancePolicy structure
        (
            ,
            address holder,
            ,
            uint256 coverageAmount,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool active
        ) = policyContract.getPolicyDetails(_policyId);
        
        require(active, "Policy is not active");
        require(msg.sender == holder, "Only policy holder can submit claims");
        require(_claimAmount <= coverageAmount, "Claim exceeds coverage");
        
        uint256 claimId = nextClaimId++;
        
        claims[claimId] = Claim({
            claimId: claimId,
            policyId: _policyId,
            claimant: msg.sender,
            claimAmount: _claimAmount,
            timestamp: block.timestamp,
            evidenceURI: _evidenceURI,
            status: ClaimStatus.PENDING,
            payoutInitiated: false
        });
        
        userClaims[msg.sender].push(claimId);
        
        emit ClaimSubmitted(claimId, _policyId, msg.sender, _claimAmount);
    }

    /// @notice Review and approve/reject a claim
    function reviewClaim(
        uint256 _claimId,
        bool _approve,
        string calldata _reason
    ) public onlyOwner {
        require(_claimId < nextClaimId, "Claim does not exist");
        Claim storage claim = claims[_claimId];
        require(claim.status == ClaimStatus.PENDING, "Claim already reviewed");
        
        if (_approve) {
            claim.status = ClaimStatus.APPROVED;
        } else {
            claim.status = ClaimStatus.REJECTED;
        }
        
        totalClaimsProcessed++;
        emit ClaimReviewed(_claimId, _approve, _reason);
    }

    /// @notice Process payout for an approved claim
    function processPayout(uint256 _claimId) public nonReentrant {
        require(_claimId < nextClaimId, "Claim does not exist");
        Claim storage claim = claims[_claimId];
        require(claim.status == ClaimStatus.APPROVED, "Claim not approved");
        require(!claim.payoutInitiated, "Payout already processed");
        require(!processedPayouts[_claimId], "Payout already processed");
        
        claim.payoutInitiated = true;
        claim.status = ClaimStatus.PAID;
        processedPayouts[_claimId] = true;
        totalPayoutsIssued++;
        
        // Transfer payout to claimant
        payable(claim.claimant).transfer(claim.claimAmount);
        
        emit ClaimPayout(_claimId, claim.claimant, claim.claimAmount);
    }

    /// @notice Example of parametric (weather) automated claim
    function autoTriggerByWeather(uint256 _policyId, int256 _threshold) public onlyOwner {
        // Fetch latest data
        (, int256 value,,,) = dataFeed.latestRoundData();
        require(value < _threshold, "Condition not met");

        // Get policy details with correct unpacking
        (
            ,
            ,
            ,
            uint256 coverageAmount,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            ,
            bool active
        ) = policyContract.getPolicyDetails(_policyId);
        require(active, "Policy not active");
        
        this.submitClaim(_policyId, coverageAmount, "Parametric trigger");
        uint256 cid = nextClaimId - 1;
        this.reviewClaim(cid, true, "Automated parametric trigger");
        this.processPayout(cid);
        
        emit ParametricTrigger(_policyId, "Weather", value);
    }

    /// @notice Get claim details
    function getClaimDetails(uint256 _claimId) external view returns (
        uint256 claimId,
        uint256 policyId,
        address claimant,
        uint256 claimAmount,
        uint256 timestamp,
        string memory evidenceURI,
        ClaimStatus status,
        bool payoutInitiated
    ) {
        require(_claimId < nextClaimId, "Claim does not exist");
        Claim memory claim = claims[_claimId];
        return (
            claim.claimId,
            claim.policyId,
            claim.claimant,
            claim.claimAmount,
            claim.timestamp,
            claim.evidenceURI,
            claim.status,
            claim.payoutInitiated
        );
    }

    /// @notice Get user's claims
    function getUserClaims(address _user) external view returns (uint256[] memory) {
        return userClaims[_user];
    }

    /// @notice Update oracle data feed
    function updateDataFeed(address _newDataFeed) external onlyOwner {
        dataFeed = AggregatorV3Interface(_newDataFeed);
    }

    /// @notice Emergency withdrawal
    function emergencyWithdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }

    /// @notice Receive function to accept Ether
    receive() external payable {}
    fallback() external payable {}
}
