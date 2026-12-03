import "@acton/io"
import "@acton/emulation/network"
import "@acton/emulation/scripts"
import "@acton/build"
import "@acton/prompts"
import "@acton/testing/assert"

import "@wrappers/MultiSig.gen"

fun main() {
    val deployer = scripts.wallet(promptWallet("Select a wallet:"));

    val alice   = scripts.wallet("alice");
    val bob     = scripts.wallet("bob");
    val charley = scripts.wallet("charley");

    var owners = createEmptyMap<uint256, ()>();
    owners.set(alice.publicKey(), ());
    owners.set(bob.publicKey(), ());
    owners.set(charley.publicKey(), ());

    val multisig = MultiSig.fromStorage({
        owners: owners,
        threshold: 2,
        totalOwners: 2,
        nextProposalId: 0,
        proposals: [],
    });

    val result = multisig.deploy(deployer.address, { value: grams("0.1") });
    val trace = result.waitForFirstTransaction();

    if (trace == null) {
        println("Deployment failed: no transaction found");
        return;
    }
    println("Deployed MultiSig at: {}", multisig.address);
}
