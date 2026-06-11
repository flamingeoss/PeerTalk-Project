// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract PeerTalk {
    enum Status { Pending, Active, Completed, Cancelled }

    struct Session {
        address student;
        address tutor;
        uint256 amount;
        uint256 startTime;
        Status status;
    }

    mapping(uint256 => Session) public sessions;
    uint256 public sessionCount;

    event SessionCreated(uint256 indexed sessionId, address student, address tutor, uint256 amount);
    event SessionConfirmed(uint256 indexed sessionId);
    event SessionCancelled(uint256 indexed sessionId);

    function createSession(address tutorAddress) external payable {
        require(msg.value > 0, "Harus kirim ETH");
        require(tutorAddress != address(0), "Alamat tutor tidak valid");
        sessions[sessionCount] = Session(msg.sender, tutorAddress, msg.value, block.timestamp, Status.Pending);
        emit SessionCreated(sessionCount, msg.sender, tutorAddress, msg.value);
        sessionCount++;
    }

    function confirmSession(uint256 sessionId) external {
        Session storage s = sessions[sessionId];
        require(msg.sender == s.student, "Hanya siswa yang bisa konfirmasi");
        require(s.status == Status.Pending, "Status tidak valid");
        s.status = Status.Completed;
        payable(s.tutor).transfer(s.amount);
        emit SessionConfirmed(sessionId);
    }

    function cancelSession(uint256 sessionId) external {
        Session storage s = sessions[sessionId];
        require(msg.sender == s.student, "Hanya siswa yang bisa batalkan");
        require(s.status == Status.Pending, "Status tidak valid");
        s.status = Status.Cancelled;
        payable(s.student).transfer(s.amount);
        emit SessionCancelled(sessionId);
    }

    function getSession(uint256 sessionId) external view returns (
        address student, address tutor, uint256 amount, uint256 startTime, Status status
    ) {
        Session storage s = sessions[sessionId];
        return (s.student, s.tutor, s.amount, s.startTime, s.status);
    }
}
