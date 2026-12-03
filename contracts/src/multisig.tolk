import "errors"
import "messages"

import "storage"

contract MultiSig {
    storage:          Storage
}

fun onInternalMessage(in: InMessage) {

    if (in.body.isEmpty()) { //enable deploy
        return;
    }

    val signature  = in.body.loadBits(512);
    val signedData = in.body.loadRef().beginParse();

    val payloadHash = signedData.hash();
    val ownerKey    = findSigningOwner(signature, payloadHash);

    val msg = lazy OwnerRequest.fromSlice(signedData);
    match (msg) {
        RequestPropose  => handlePropose(msg, ownerKey),
        RequestVote     => handleVote(msg, ownerKey),
        RequestExecute  => handleExecute(msg),
        RequestCleanup  => handleCleanup(msg),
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
    assert (!isExpired(req.deadline))  throw ERR_PROPOSAL_EXPIRED;

    var st = Storage.load();
    st.appendProposal(ownerKey, req.deadline, req.outgoingMsg);
    st.save();
}

fun handleVote(req: RequestVote, ownerKey: uint256) {
    var st = Storage.load();
    var proposal = st.loadProposalOrThrow(req.proposalId);

    assert (!isExpired(proposal.deadline))  throw ERR_PROPOSAL_EXPIRED;

    val r = proposal.voters.get(ownerKey);
    assert (!r.isFound) throw ERR_ALREADY_VOTED;

    proposal.voters.set(ownerKey, ());
    proposal.votesCount += 1;
    st.proposals.set(req.proposalId, proposal);
    st.save();
}

fun isExpired(deadline: uint32): bool {
    return deadline <= blockchain.now();
}

fun handleExecute(req: RequestExecute) {
    var st = lazy Storage.load();
    var proposal = st.loadProposalOrThrow(req.proposalId);
    assert (proposal.deadline > blockchain.now())  throw ERR_PROPOSAL_EXPIRED;
    assert (proposal.votesCount >= st.threshold)  throw ERR_NOT_ENOUGH_VOTES;
    sendRawMessage(proposal.outgoingMsg, SEND_MODE_REGULAR);
    st.proposals.delete(req.proposalId);
    st.save();
}

fun handleCleanup(req: RequestCleanup) {
    var st = lazy Storage.load();
    val proposal = st.loadProposalOrThrow(req.proposalId);
    assert (isExpired(proposal.deadline))  throw ERR_PROPOSAL_ALIVE;
    st.proposals.delete(req.proposalId);
    st.save();
}
