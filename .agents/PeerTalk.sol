// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title PeerTalk – Decentralized P2P Marketplace untuk Tutor Bahasa Inggris Native
/// @notice Siswa mengunci pembayaran di smart contract, dana otomatis lepas ke tutor setelah sesi dikonfirmasi
contract PeerTalk is Ownable, ReentrancyGuard {

    // ─── Structs ───────────────────────────────────────────────────────────────

    enum SessionStatus { Pending, Active, Completed, Cancelled }

    struct Session {
        address student;     // alamat siswa (yang bayar)
        address tutor;       // alamat tutor (penerima dana)
        uint256 amount;      // jumlah ETH yang dikunci (dalam wei)
        uint256 startTime;   // timestamp sesi dibuat
        SessionStatus status;
    }

    // ─── State Variables ───────────────────────────────────────────────────────

    uint256 public sessionCount;
    mapping(uint256 => Session) public sessions;

    // ─── Events ────────────────────────────────────────────────────────────────

    event SessionCreated(uint256 indexed sessionId, address indexed student, address indexed tutor, uint256 amount);
    event SessionCompleted(uint256 indexed sessionId, address indexed tutor, uint256 amount);
    event SessionCancelled(uint256 indexed sessionId, address indexed student, uint256 refund);

    // ─── Constructor ───────────────────────────────────────────────────────────

    constructor() Ownable(msg.sender) {}

    // ─── Functions ─────────────────────────────────────────────────────────────

    /// @notice Siswa membuat sesi dan mengunci pembayaran
    /// @param tutorAddress Alamat wallet tutor yang akan menerima dana
    function createSession(address tutorAddress) external payable {
        require(msg.value > 0, "Pembayaran harus lebih dari 0");
        require(tutorAddress != address(0), "Alamat tutor tidak valid");
        require(tutorAddress != msg.sender, "Siswa tidak bisa menjadi tutor sendiri");

        uint256 sessionId = sessionCount++;

        sessions[sessionId] = Session({
            student: msg.sender,
            tutor: tutorAddress,
            amount: msg.value,
            startTime: block.timestamp,
            status: SessionStatus.Pending
        });

        emit SessionCreated(sessionId, msg.sender, tutorAddress, msg.value);
    }

    /// @notice Siswa mengkonfirmasi sesi selesai → dana otomatis dikirim ke tutor
    /// @param sessionId ID sesi yang ingin dikonfirmasi
    function confirmSession(uint256 sessionId) external nonReentrant {
        Session storage s = sessions[sessionId];

        require(s.student == msg.sender, "Hanya siswa yang bisa konfirmasi");
        require(s.status == SessionStatus.Pending, "Sesi tidak dalam status Pending");

        s.status = SessionStatus.Completed;

        // Kirim dana langsung ke tutor tanpa potongan
        (bool success, ) = payable(s.tutor).call{value: s.amount}("");
        require(success, "Transfer ke tutor gagal");

        emit SessionCompleted(sessionId, s.tutor, s.amount);
    }

    /// @notice Siswa membatalkan sesi (hanya dalam 1 jam pertama) → refund
    /// @param sessionId ID sesi yang ingin dibatalkan
    function cancelSession(uint256 sessionId) external nonReentrant {
        Session storage s = sessions[sessionId];

        require(s.student == msg.sender, "Hanya siswa yang bisa batalkan");
        require(s.status == SessionStatus.Pending, "Sesi tidak dalam status Pending");
        require(block.timestamp <= s.startTime + 1 hours, "Batas waktu pembatalan sudah lewat");

        s.status = SessionStatus.Cancelled;

        // Kembalikan dana ke siswa
        (bool success, ) = payable(s.student).call{value: s.amount}("");
        require(success, "Refund ke siswa gagal");

        emit SessionCancelled(sessionId, s.student, s.amount);
    }

    /// @notice Ambil detail sesi berdasarkan ID
    function getSession(uint256 sessionId) external view returns (
        address student,
        address tutor,
        uint256 amount,
        uint256 startTime,
        SessionStatus status
    ) {
        Session storage s = sessions[sessionId];
        return (s.student, s.tutor, s.amount, s.startTime, s.status);
    }
}
