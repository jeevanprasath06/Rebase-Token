// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/*
 RebaseToken: elastic-supply ERC20 using gons/fragments pattern.
 - Owner can call rebase() to change total supply by a multiplier or delta.
 - Balances scale proportionally without iterating holders.
 - NOTE: Allowances use fragment units (normal ERC20 style).
 - Not suitable for centralized exchanges without prior coordination.
*/

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from,address to,uint256 amount) external returns (bool);
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}

contract RebaseToken is IERC20 {
    string public name;
    string public symbol;
    uint8 public immutable decimals;

    // total fragments (what users see) and gons bookkeeping:
    uint256 private _totalSupply; // fragments
    uint256 private constant MAX_UINT = type(uint256).max;

    // TOTAL_GONS must be multiple of initial supply to keep integer _gonsPerFragment
    uint256 private immutable TOTAL_GONS;
    uint256 private _gonsPerFragment;

    mapping(address => uint256) private _gonBalances;
    mapping(address => mapping(address => uint256)) private _allowances;

    // Access control
    address public owner;
    bool public rebasePaused;

    // Events
    event Rebase(uint256 indexed epoch, uint256 prevSupply, uint256 newSupply);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event RebasePaused(bool paused);

    modifier onlyOwner() {
        require(msg.sender == owner, "RebaseToken: caller is not owner");
        _;
    }

    constructor(
        string memory _name,
        string memory _symbol,
        uint8 _decimals,
        uint256 initialSupply, // in fragment units (with decimals)
        address initialOwner
    ) {
        require(initialSupply > 0, "initialSupply must be > 0");
        name = _name;
        symbol = _symbol;
        decimals = _decimals;

        owner = initialOwner == address(0) ? msg.sender : initialOwner;

        // Setup TOTAL_GONS as the largest uint256 divisible by initialSupply
        // So _gonsPerFragment = TOTAL_GONS / initialSupply is integer
        TOTAL_GONS = MAX_UINT - (MAX_UINT % initialSupply);
        _totalSupply = initialSupply;

        _gonsPerFragment = TOTAL_GONS / _totalSupply;

        // mint initial supply to owner in gon units
        uint256 ownerGons = initialSupply * _gonsPerFragment;
        _gonBalances[owner] = ownerGons;

        emit Transfer(address(0), owner, initialSupply);
        emit OwnershipTransferred(address(0), owner);
    }

    // ============ ERC20 read =============
    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view override returns (uint256) {
        return _gonBalances[account] / _gonsPerFragment;
    }

    function allowance(address owner_, address spender) external view override returns (uint256) {
        return _allowances[owner_][spender];
    }

    // ============ ERC20 write =============
    function _transfer(address sender, address recipient, uint256 amount) internal {
        require(sender != address(0), "transfer from zero");
        require(recipient != address(0), "transfer to zero");
        require(amount <= balanceOf(sender), "insufficient balance");

        uint256 gonValue = amount * _gonsPerFragment;

        _gonBalances[sender] -= gonValue;
        _gonBalances[recipient] += gonValue;

        emit Transfer(sender, recipient, amount);
    }

    function transfer(address to, uint256 amount) external override returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external override returns (bool) {
        _allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from,address to,uint256 amount) external override returns (bool) {
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "transferFrom: allowance exceeded");
        _allowances[from][msg.sender] = currentAllowance - amount;
        emit Approval(from, msg.sender, _allowances[from][msg.sender]);

        _transfer(from, to, amount);
        return true;
    }

    // ============ Rebase logic =============
    /**
     * @notice Rebase adjusts `_totalSupply` to `newTotalSupply`. All balances scale automatically.
     * @param epoch A monotonic epoch id for off-chain tracking.
     * @param newTotalSupply New desired total supply in fragment units.
     *
     * Requirements:
     * - onlyOwner
     * - rebase not paused
     * - newTotalSupply > 0
     *
     * Emits a Rebase(epoch, prevSupply, newSupply) event.
     */
    function rebase(uint256 epoch, uint256 newTotalSupply) external onlyOwner returns (uint256) {
        require(!rebasePaused, "rebase paused");
        require(newTotalSupply > 0, "newTotalSupply must be > 0");
        uint256 prevSupply = _totalSupply;
        if (newTotalSupply == prevSupply) {
            emit Rebase(epoch, prevSupply, _totalSupply);
            return _totalSupply;
        }

        _totalSupply = newTotalSupply;

        // recalc gonsPerFragment. integer division safe because TOTAL_GONS divisible by newTotalSupply only if newTotalSupply divides TOTAL_GONS.
        // To maintain integer math, we compute _gonsPerFragment = TOTAL_GONS / _totalSupply (floor). This may leave tiny rounding slack.
        _gonsPerFragment = TOTAL_GONS / _totalSupply;

        emit Rebase(epoch, prevSupply, _totalSupply);
        return _totalSupply;
    }

    // pause/unpause rebase in case of emergency
    function setRebasePaused(bool paused) external onlyOwner {
        rebasePaused = paused;
        emit RebasePaused(paused);
    }

    // change owner
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "new owner zero");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    // ============ Helpers & view =============
    function gonsPerFragment() external view returns (uint256) {
        return _gonsPerFragment;
    }

    function gonBalanceOf(address account) external view returns (uint256) {
        return _gonBalances[account];
    }
}
