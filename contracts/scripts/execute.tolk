import "@acton/io"
import "@acton/crypto"
import "@acton/emulation/network"
import "@acton/emulation/scripts"

import "@contracts/messages"

const MULTISIG = address("kQCaX10OwGtfy41mYA9qA6rlaJ7k_TtuH-sZQu4BXLrlrlnm");

fun main() {
    val executor = scripts.wallet("bob");
    val requestCell = RequestExecute {
        proposalId: 0,
    }.toCell();

    val signature = crypto.sign(executor.privateKey(), requestCell);
    val body = beginCell()
        .storeSlice(signature)
        .storeRef(requestCell)
        .endCell();

    val res = net.send(executor.address, createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   MULTISIG,
        body:   body,
    }));
    res.waitForFirstTransaction();
    println("Execute sent by {}", executor.address);
}
