// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (c) 2025 Morpho Association
pragma solidity ^0.8.0;

import {Test} from "../../lib/forge-std/src/Test.sol";
import {Midnight} from "../../src/Midnight.sol";

/// @dev Intentionally unsafe helper used to model a user-authorized periphery contract
/// with an arbitrary external-call surface.
contract InsecureAuthorizedHelper {
    function execute(address target, bytes calldata data) external returns (bytes memory) {
        (bool success, bytes memory returnData) = target.call(data);
        require(success, "EXECUTE_FAILED");
        return returnData;
    }
}

contract AuthorizationTransitivityTest is Test {
    Midnight internal midnight;
    InsecureAuthorizedHelper internal helper;

    address internal user = makeAddr("user");
    address internal attacker = makeAddr("attacker");

    function setUp() public {
        midnight = new Midnight();
        helper = new InsecureAuthorizedHelper();
    }

    function testUnauthorizedAttackerCannotGrantDirectAuthorization() public {
        vm.prank(attacker);
        vm.expectRevert();
        midnight.setIsAuthorized(attacker, true, user);

        assertFalse(midnight.isAuthorized(user, attacker));
    }

    function testAuthorizedHelperCanGrantPersistentAuthorizationToAttacker() public {
        vm.prank(user);
        midnight.setIsAuthorized(address(helper), true, user);

        assertTrue(midnight.isAuthorized(user, address(helper)));
        assertFalse(midnight.isAuthorized(user, attacker));

        vm.prank(attacker);
        helper.execute(
            address(midnight), abi.encodeCall(Midnight.setIsAuthorized, (attacker, true, user))
        );

        assertTrue(midnight.isAuthorized(user, attacker));
    }
}
