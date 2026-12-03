import "@acton/emulation/network"
import "@acton/emulation/testing"
import "@acton/testing/expect"
import "@acton/crypto"
import "@acton/testing/fuzz"

import "@wrappers/MultiSig.gen"
import "@contracts/storage"
import "@contracts/messages"
import "@contracts/errors"

fun setupTest(): (MultiSig, KeyPair, KeyPair, KeyPair, Treasury) {
    val deployer = testing.treasury("deployer");
    val stranger = testing.treasury("bob");

    val alice = crypto.generateKeyPair();
    val bob   = crypto.generateKeyPair();
    val charley   = crypto.generateKeyPair();

    expect( alice.publicKey != bob.publicKey ).toBeTrue();

    var owners: map<uint256, ()> = [];
    owners.set(alice.publicKey, ());
    owners.set(bob.publicKey, ());

    val storage = Storage {
        owners: owners,
        threshold: 2,
        totalOwners: 2,
        nextProposalId: 0,
        proposals: [],
    };

    val contract = MultiSig.fromStorage(storage);
    val res = contract.deploy(deployer.address, { value: grams("0.05") });
    expect(res).toHaveSuccessfulDeploy({
        to: contract.address,
    });

    return (contract, alice, bob, charley, stranger);
}

get fun `test two unique votes opens execute`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    expect(isSignatureValid(requestCell0.hash(), signature0, alice.publicKey)).toBeTrue();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;

    val request1 = RequestVote {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveSuccessfulTx({ to: contract.address });

    val signature2 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody2 = beginCell()
        .storeSlice(signature2)
        .storeRef(requestCell1)
        .endCell();

    val request3 = RequestExecute {
        proposalId: proposalId,
    };

    val requestCell3 = request3.toCell();
    val signature3 = crypto.sign(alice.privateKey, requestCell3);
    val signedBody3 = beginCell()
        .storeSlice(signature3)
        .storeRef(requestCell3)
        .endCell();

    val msg3 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody3,
    });

    val res3 = net.send(contract.address, msg3);
    expect(res3).toHaveSuccessfulTx({ to: contract.address });
}

get fun `test creator can not vote`() {
    val (contract, alice, _bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val request1 = RequestVote {
        proposalId: 0,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(alice.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveFailedTx({exitCode: ERR_ALREADY_VOTED,});

}

get fun `test create expired proposals prohibited (now)`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now(),
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveFailedTx({exitCode: ERR_PROPOSAL_EXPIRED,});
}

get fun `test create expired proposals prohibited (past)`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() - 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveFailedTx({exitCode: ERR_PROPOSAL_EXPIRED,});
}

get fun `test vote for expired proposal disabled`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;
    testing.setNow(blockchain.now() + 2);

    val request1 = RequestVote {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveFailedTx({exitCode: ERR_PROPOSAL_EXPIRED,});
}

get fun `test invalid proposal identifier detected`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 1;

    val request1 = RequestVote {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveFailedTx({exitCode: ERR_NO_SUCH_PROPOSAL,});
}

get fun `test execute disabled while votes not enough`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    expect(isSignatureValid(requestCell0.hash(), signature0, alice.publicKey)).toBeTrue();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;

    val request3 = RequestExecute {
        proposalId: proposalId,
    };

    val requestCell3 = request3.toCell();
    val signature3 = crypto.sign(bob.privateKey, requestCell3);
    val signedBody3 = beginCell()
        .storeSlice(signature3)
        .storeRef(requestCell3)
        .endCell();

    val msg3 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody3,
    });

    val res3 = net.send(contract.address, msg3);
    expect(res3).toHaveFailedTx({exitCode: ERR_NOT_ENOUGH_VOTES,});
}

get fun `test cleanup (not expired and then expired)`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;

    val request1 = RequestCleanup {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveFailedTx({exitCode: ERR_PROPOSAL_ALIVE,});
    testing.setNow(blockchain.now() + 2);

    val res2 = net.send(contract.address, msg1);
    expect(res2).toHaveSuccessfulTx({ to: contract.address });

    val res3 = net.send(contract.address, msg1);
    expect(res3).toHaveFailedTx({exitCode: ERR_NO_SUCH_PROPOSAL,});
}

get fun `test can not execute too late`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    expect(isSignatureValid(requestCell0.hash(), signature0, alice.publicKey)).toBeTrue();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;

    val request1 = RequestVote {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveSuccessfulTx({ to: contract.address });

    val signature2 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody2 = beginCell()
        .storeSlice(signature2)
        .storeRef(requestCell1)
        .endCell();

    val request3 = RequestExecute {
        proposalId: proposalId,
    };

    testing.setNow(blockchain.now() + 1);

    val requestCell3 = request3.toCell();
    val signature3 = crypto.sign(alice.privateKey, requestCell3);
    val signedBody3 = beginCell()
        .storeSlice(signature3)
        .storeRef(requestCell3)
        .endCell();

    val msg3 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody3,
    });

    val res3 = net.send(contract.address, msg3);
    expect(res3).toHaveFailedTx({exitCode: ERR_PROPOSAL_EXPIRED,});
}

get fun `test alient can not vote`() {
    val (contract, alice, bob, charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;

    val request1 = RequestVote {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(charley.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveFailedTx({exitCode: ERR_NOT_AN_OWNER,});
}

get fun `test alient can not propose`() {
    val (contract, alice, bob, charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();

    val signature2 = crypto.sign(charley.privateKey, requestCell0);
    val signedBody2 = beginCell()
        .storeSlice(signature2)
        .storeRef(requestCell0)
        .endCell();

    val msg2 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody2,
    });

    val res2 = net.send(contract.address, msg2);
    expect(res2).toHaveFailedTx({exitCode: ERR_NOT_AN_OWNER,});
}

get fun `test double execute prohibited`() {
    val (contract, alice, bob, _charley, stranger) = setupTest();


    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val request0 = RequestPropose {
        deadline: blockchain.now() + 1,
        outgoingMsg: outgoing,
    };

    val requestCell0 = request0.toCell();
    val signature0 = crypto.sign(alice.privateKey, requestCell0);
    val signedBody0 = beginCell()
        .storeSlice(signature0)
        .storeRef(requestCell0)
        .endCell();

    expect(isSignatureValid(requestCell0.hash(), signature0, alice.publicKey)).toBeTrue();

    val msg0 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody0,
    });

    val res0 = net.send(contract.address, msg0);
    expect(res0).toHaveSuccessfulTx({ to: contract.address });

    val proposalId = 0;

    val request1 = RequestVote {
        proposalId: proposalId,
    };
    val requestCell1 = request1.toCell();
    val signature1 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody1 = beginCell()
        .storeSlice(signature1)
        .storeRef(requestCell1)
        .endCell();

    val msg1 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.15"),
        dest:   contract.address,
        body:   signedBody1,
    });

    val res1 = net.send(contract.address, msg1);
    expect(res1).toHaveSuccessfulTx({ to: contract.address });

    val signature2 = crypto.sign(bob.privateKey, requestCell1);
    val signedBody2 = beginCell()
        .storeSlice(signature2)
        .storeRef(requestCell1)
        .endCell();

    val request3 = RequestExecute {
        proposalId: proposalId,
    };

    val requestCell3 = request3.toCell();
    val signature3 = crypto.sign(alice.privateKey, requestCell3);
    val signedBody3 = beginCell()
        .storeSlice(signature3)
        .storeRef(requestCell3)
        .endCell();

    val msg3 = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody3,
    });

    val res3 = net.send(contract.address, msg3);
    expect(res3).toHaveSuccessfulTx({ to: contract.address });

    val res4 = net.send(contract.address, msg3);
    expect(res4).toHaveFailedTx({exitCode: ERR_NO_SUCH_PROPOSAL,});
}

@test.fuzz(256)
get fun `test fuzz propose accepts deadline strictly in the future`(shift: int) {
    val (contract, alice, _bob, _charley, stranger) = setupTest();

    val offset = fuzz.bound(shift, -1, 2_000_000_000);
    val deadline = blockchain.now() + offset;

    val outgoing = createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.01"),
        dest:   stranger.address,
    }).messageCell;

    val requestCell = RequestPropose {
        deadline: deadline,
        outgoingMsg: outgoing,
    }.toCell();

    val signature = crypto.sign(alice.privateKey, requestCell);
    val signedBody = beginCell()
        .storeSlice(signature)
        .storeRef(requestCell)
        .endCell();

    val res = net.send(stranger.address, createMessage({
        bounce: BounceMode.NoBounce,
        value:  grams("0.05"),
        dest:   contract.address,
        body:   signedBody,
    }));

    if (offset > 0) {
        expect(res).toHaveSuccessfulTx({ to: contract.address });
    } else {
        expect(res).toHaveFailedTx({ exitCode: ERR_PROPOSAL_EXPIRED });
    }
}
