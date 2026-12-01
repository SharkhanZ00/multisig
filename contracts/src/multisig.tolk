import "errors"
import "messages"

import "storage"

contract MultiSig {
    storage:          Storage
}

fun onInternalMessage(_in: InMessage) {
    // check in top up
}

fun onExternalMessage(cs: slice) {
    val signature  = cs.loadBits(512);
    val signedData = cs;

    val payloadHash = signedData.hash();
    val ownerKey    = findSigningOwner(signature, payloadHash);

    val msg = lazy OwnerRequest.fromSlice(signedData);
    match (msg) {
        RequestPropose  => handlePropose(msg, ownerKey),
        RequestVote     => handleVote(msg, ownerKey),
        RequestExecute  => /*handleExecute(msg)*/{},      // исполнить может любой
        RequestCleanup  => /*handleCleanup(msg)*/{},      // подчистить — тоже любой
    }
}

fun findSigningOwner(signature: slice, hash: int): uint256 {
    val st = lazy Storage.load();
    var r  = st.owners.findFirst();
    while (r.isFound) {
        val candidate = r.getKey();
        if (isSignatureValid(hash, signature, candidate)) {
            return candidate;
        }
        r = st.owners.iterateNext(r);
    }
    throw ERR_NOT_AN_OWNER;
}

get fun getProposal(id: uint32) {
    val st = lazy Storage.load();
    val r  = st.proposals.get(id);
    return r.isFound ? r.loadValue() : null;
}

get fun getThreshold(): uint8 {
    val st = lazy Storage.load();
    return st.threshold;
}

fun handlePropose(req: RequestPropose, ownerKey: uint256) {
    var st = lazy Storage.load();

    st.appendProposal(ownerKey, req.deadline, req.outgoingMsg);
    st.save();
}

fun handleVote(req: RequestVote, ownerKey: uint256) {
    /*val st = lazy Storage.load();
    val proposal = loadProposalOrThrow(st, req.proposalId);

    assert (!st.isExpired(proposal))  throw ERR_PROPOSAL_EXPIRED;
    // вот здесь и живут dictionaries: сначала «не голосовал ли»,
    val r = proposal.voters.get(pubhash);
    assert (!r.isFound) throw ERR_ALREADY_VOTED;

    // потом помечаем, и только потом инкрементируем
    proposal.voters.set(pubhash, {});
    proposal.votesCount += 1;
    st.proposals.set(req.proposalId, proposal);
    st.save();*/
}
