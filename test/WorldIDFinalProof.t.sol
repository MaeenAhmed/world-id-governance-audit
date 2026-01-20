// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

import "forge-std/Test.sol";
import {WorldIDIdentityManagerImplV1} from "../src/WorldIDIdentityManagerImplV1.sol";
import {UUPSUpgradeable} from "../lib/openzeppelin-contracts-upgradeable/contracts/proxy/utils/UUPSUpgradeable.sol";

// عقد خبيث متوافق مع UUPS
contract MaliciousUUPS is UUPSUpgradeable {
    function _authorizeUpgrade(address newImplementation) internal override {}
    // يمكن إضافة أي كود خبيث هنا
}

contract WorldIDFinalProof is Test {
    WorldIDIdentityManagerImplV1 constant MANAGER = WorldIDIdentityManagerImplV1(payable(0xf7134CE138832c1456F2a91D64621eE90c2bddEa));
    address constant OFFICIAL_ADMIN = 0x96d55BD9c8C4706FED243c1e15825FF7854920fA;
    address constant UNKNOWN_OWNER = 0xc534a745bFfaF9466Ed7B47fA23B0177b99A3e77;

    function setUp() public {
        string[] memory rpcUrls = vm.envString("ETH_RPC_URL", ";");
        vm.createSelectFork(rpcUrls[0]);
    }

    function test_ProveGovernanceChaos() public {
        console.log("--- Test 1: Proving Governance Chaos ---");
        address currentOwner = MANAGER.owner();
        assertNotEq(currentOwner, OFFICIAL_ADMIN, "Owner IS the official admin!");
        assertEq(currentOwner, UNKNOWN_OWNER, "Owner has changed!");
        console.log("[PASS] Governance Chaos Confirmed: The designated Admin is NOT the owner.");
    }

    function test_ProveAdminIsPowerless() public {
        console.log("\n--- Test 2: Proving Official Admin is Powerless ---");
        vm.startPrank(OFFICIAL_ADMIN);
        vm.expectRevert("Ownable: caller is not the owner");
        MANAGER.upgradeTo(address(this));
        vm.stopPrank();
        console.log("[PASS] Deadlock Confirmed: The Official Admin is rejected.");
    }

    function test_ProveUnknownOwnerHasControl() public {
        console.log("\n--- Test 3: Proving the UNKNOWN Owner has full control ---");
        
        // 1. إنشاء العقد الخبيث
        MaliciousUUPS maliciousContract = new MaliciousUUPS();

        // 2. محاكاة المالك المجهول وهو يقوم بالترقية
        vm.startPrank(UNKNOWN_OWNER);
        MANAGER.upgradeTo(address(maliciousContract));
        vm.stopPrank();

        // 3. التحقق من أن الترقية تمت بنجاح
        bytes32 implSlot = 0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;
        address newImplementation = address(uint160(uint256(vm.load(address(MANAGER), implSlot))));
        assertEq(newImplementation, address(maliciousContract));

        console.log("[PASS] UNKNOWN Owner successfully upgraded the system. Full control confirmed.");
    }
}
