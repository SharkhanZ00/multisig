import "@acton/io"
import "@acton/crypto"
import "@acton/emulation/network"
import "@acton/emulation/scripts"

import "@contracts/messages"

const MULTISIG = address("kQCaX10OwGtfy41mYA9qA6rlaJ7k_TtuH-sZQu4BXLrlrlnm");

fun main() {
    val proposer = scripts.wallet("alice");

    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   address("kQCzvhgXzD1Fsw-Wsmer6MIGWx8gXOHRird3e7eaE3myykSO"),
    }).messageCell;

    val deadline = blockchain.now() + 3600;

    val requestCell = RequestPropose {
        deadline: deadline,
        outgoingMsg: outgoing,
    }.toCell();

    val signature = crypto.sign(proposer.privateKey(), requestCell);
    val signedBody = beginCell()
        .storeSlice(signature)
        .storeRef(requestCell)
        .endCell();

    val res = net.send(proposer.address, createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   MULTISIG,
        body:   signedBody,
    }));
    res.waitForFirstTransaction();
    println("Proposal created by {}", proposer.address);
}
