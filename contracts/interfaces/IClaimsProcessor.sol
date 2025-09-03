// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IClaimsProcessor {
    function reviewClaim(uint256 _claimId, bool _approve, string calldata _reason) external;
    
    function claims(uint256 _claimId) external view returns (
        uint256 claimId,
        uint256 policyId,
        address claimant,
        uint256 claimAmount,
        uint256 timestamp,
        string memory evidenceURI,
        uint8 status,
        bool payoutInitiated
    );
}
