import "errors"

struct Proposal {
    id:          uint32;
    createdAt:   uint32;
    deadline:    uint32;
    votesCount:  uint8;
    voters:      map<uint256, ()>;
    outgoingMsg: cell;
}

struct Storage {
    owners:         map<uint256, ()>; // owners database
    threshold:      uint8;            // qorum to enable execute
    totalOwners:    uint8;            // cached size of owners
    nextProposalId: uint32;
    proposals:      map<uint32, Proposal>;
}

fun Storage.load() {
    return Storage.fromCell(contract.getData())
}

fun Storage.save(self) {
    contract.setData(self.toCell())
}

fun Storage.isOwner(self, pubhash: uint256): bool {
    return self.owners.exists(pubhash)
}

fun Storage.isExpired(deadline: uint32): bool {
    return deadline <= blockchain.now()
}

fun Storage.appendProposal(mutate self, ownerKey: uint256, deadline: uint32, outgoingMsg: cell) {
    assert (!Storage.isExpired(deadline))  throw ERR_PROPOSAL_EXPIRED;

    val id = self.nextProposalId;
    self.nextProposalId = id + 1;
    var voters0: map<uint256, ()> = [];
    voters0.set(ownerKey, ());
    val item = Proposal {
        id: id,
        createdAt: blockchain.now(),
        deadline: deadline,
        votesCount: 0,
        voters: voters0,
        outgoingMsg: outgoingMsg
    };
    self.proposals.set(id, item);
}
