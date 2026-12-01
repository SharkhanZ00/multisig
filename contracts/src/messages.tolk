
struct (0x00000001) RequestPropose {
    deadline:    uint32;  // unix-time to burn
    outgoingMsg: cell;    // message in raw state
}

struct (0x00000002) RequestVote {
    proposalId: uint32;
}

struct (0x00000003) RequestExecute {
    proposalId: uint32;
}

struct (0x00000004) RequestCleanup {
    proposalId: uint32;
}

type OwnerRequest = RequestPropose | RequestVote | RequestExecute | RequestCleanup;
