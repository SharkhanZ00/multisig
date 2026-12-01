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

fun Storage.isExpired(self, proposal: Proposal): bool {
    return proposal.deadline <= blockchain.now()
}
