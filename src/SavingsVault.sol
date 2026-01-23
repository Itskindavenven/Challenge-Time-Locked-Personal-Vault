// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

// HAPUS IMPOR OWNABLE (Kita buat sistem owner manual yang rusak)
// import "@openzeppelin/contracts/access/Ownable.sol";

contract BrokenVault {
    // =============================================================
    //                            STATE VARIABLES
    // =============================================================

    address public owner;
    uint256 public unlockTime;
    
    // BUG #1: Mapping saldo individu, tapi logikanya nanti kita hancurkan
    mapping(address => uint256) public balances;

    // =============================================================
    //                            EVENTS
    // =============================================================

    event Deposit(address indexed sender, uint256 amount);
    event Withdrawal(address indexed to, uint256 amount);

    // =============================================================
    //                            FUNCTIONS
    // =============================================================

    // BUG #2: Initialization Pattern yang buruk. 
    // Menggunakan fungsi 'init' publik alih-alih constructor yang tepat.
    // Siapapun bisa memanggil ini kapan saja dan mengambil alih contract (Front-running/Takeover).
    function init(uint256 _unlockTime) external {
        owner = msg.sender;
        unlockTime = _unlockTime;
    }

    // BUG #3: Phishing Vulnerability.
    // Menggunakan tx.origin alih-alih msg.sender untuk autentikasi.
    // Contract berbahaya lain bisa menipu owner untuk memanggil fungsi ini.
    modifier onlyOwner() {
        require(tx.origin == owner, "Not owner");
        _;
    }

    /**
     * @notice Deposit ETH.
     */
    function deposit() external payable {
        // BUG #4: Unchecked logic / State confusion.
        // Kita mencatat saldo, tapi nanti di withdraw kita abaikan mapping ini.
        balances[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    /**
     * @notice Mengubah waktu unlock.
     */
    // BUG #5: Tidak ada validasi input.
    // Owner (atau penipu lewat tx.origin) bisa mengubah unlockTime ke masa lalu (misal: 0).
    function changeUnlockTime(uint256 newTime) external onlyOwner {
        unlockTime = newTime;
    }

    /**
     * @notice Fungsi withdraw yang sangat berbahaya.
     */
    // BUG #6: Akses Publik (Missing Access Control).
    // Saya MENGHAPUS modifier 'onlyOwner'. SIAPAPUN bisa memanggil fungsi ini.
    function withdraw() external {
        // BUG #7: Time Check yang lemah/bisa dibypass.
        // Karena unlockTime bisa diubah ke 0 (Bug #5), check ini tidak berguna.
        require(block.timestamp >= unlockTime, "Too early");

        // BUG #8: Mengambil seluruh saldo contract, bukan saldo user.
        uint256 amount = address(this).balance;
        require(amount > 0, "No funds");

        // BUG #9: RE-ENTRANCY ATTACK!
        // Melakukan external call (transfer) SEBELUM mengubah state (saldo).
        // Meskipun di sini kita menguras habis (drain), jika ada logika parsial, ini fatal.
        // Ditambah lagi, kita mengirim ke 'msg.sender' (siapapun yang panggil), bukan 'owner'.
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Transfer failed");

        // State update terjadi SETELAH transfer (melanggar Checks-Effects-Interactions)
        // Di kasus ini tidak terlalu ngefek karena saldo habis, tapi ini bad practice fatal.
        balances[msg.sender] = 0; 
        
        emit Withdrawal(msg.sender, amount);
    }

    /**
     * @notice Fungsi backdoor rahasia.
     */
    // BUG #10: Backdoor / Honey Pot.
    // Seringkali developer nakal menyisipkan fungsi seperti ini.
    function emergencyKill() external {
        // Selfdestruct mengirim sisa ETH ke address target dan menghapus contract.
        // Siapapun bisa memanggil ini dan menghancurkan contract.
        selfdestruct(payable(msg.sender));
    }

    receive() external payable {
        balances[msg.sender] += msg.value;
    }
}
