import "@acton/io"
import "@acton/crypto"
import "@acton/emulation/network"
import "@acton/emulation/scripts"

import "@contracts/messages"

const MULTISIG = address("kQCaX10OwGtfy41mYA9qA6rlaJ7k_TtuH-sZQu4BXLrlrlnm");

fun main() {
    val voter = scripts.wallet("bob");

    val requestCell = RequestVote {
        proposalId: 0,
    }.toCell();

    val signature = crypto.sign(voter.privateKey(), requestCell);
    val signedBody = beginCell()
        .storeSlice(signature)
        .storeRef(requestCell)
        .endCell();

    val res = net.send(voter.address, createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   MULTISIG,
        body:   signedBody,
    }));
    res.waitForFirstTransaction();
    println("Vote cast by {}", voter.address);
}
