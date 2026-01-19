// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract Marketplace is ReentrancyGuard {
    struct Listing {
        address seller;
        uint256 price;
    }

    struct Offer {
        address offerer;
        uint256 price;
        bool active;
    }

    mapping(address => mapping(uint256 => Listing)) public listings;
    // nftAddress => tokenId => offerer => Offer
    mapping(address => mapping(uint256 => mapping(address => Offer))) public offers;

    event ItemListed(address indexed seller, address indexed nftAddress, uint256 indexed tokenId, uint256 price);
    event ItemCanceled(address indexed seller, address indexed nftAddress, uint256 indexed tokenId);
    event ItemBought(address indexed buyer, address indexed nftAddress, uint256 indexed tokenId, uint256 price);
    
    event OfferCreated(address indexed offerer, address indexed nftAddress, uint256 indexed tokenId, uint256 price);
    event OfferAccepted(address indexed seller, address indexed offerer, address indexed nftAddress, uint256 tokenId, uint256 price);
    event OfferCanceled(address indexed offerer, address indexed nftAddress, uint256 indexed tokenId);

    function list(address nftAddress, uint256 tokenId, uint256 price) external nonReentrant {
        require(price > 0, "Price must be > 0");
        IERC721 nft = IERC721(nftAddress);
        require(nft.ownerOf(tokenId) == msg.sender, "Not owner");
        require(nft.isApprovedForAll(msg.sender, address(this)) || nft.getApproved(tokenId) == address(this), "Not approved");

        listings[nftAddress][tokenId] = Listing(msg.sender, price);
        emit ItemListed(msg.sender, nftAddress, tokenId, price);
    }

    function buy(address nftAddress, uint256 tokenId) external payable nonReentrant {
        Listing memory listing = listings[nftAddress][tokenId];
        require(listing.price > 0, "Not listed");
        require(listing.seller != msg.sender, "Seller cannot buy");
        require(msg.value >= listing.price, "Insufficient funds");

        delete listings[nftAddress][tokenId];
        
        // Transfer NFT
        IERC721(nftAddress).safeTransferFrom(listing.seller, msg.sender, tokenId);
        
        // Pay seller
        payable(listing.seller).transfer(listing.price);

        emit ItemBought(msg.sender, nftAddress, tokenId, listing.price);
    }

    function cancel(address nftAddress, uint256 tokenId) external nonReentrant {
        Listing memory listing = listings[nftAddress][tokenId];
        require(listing.seller == msg.sender, "Not seller");
        
        delete listings[nftAddress][tokenId];
        emit ItemCanceled(msg.sender, nftAddress, tokenId);
    }

    function makeOffer(address nftAddress, uint256 tokenId) external payable nonReentrant {
        require(msg.value > 0, "Offer must be > 0");
        require(IERC721(nftAddress).ownerOf(tokenId) != msg.sender, "Owner cannot make offer");
        Offer storage existingOffer = offers[nftAddress][tokenId][msg.sender];
        require(!existingOffer.active, "Offer already exists");

        offers[nftAddress][tokenId][msg.sender] = Offer(msg.sender, msg.value, true);
        emit OfferCreated(msg.sender, nftAddress, tokenId, msg.value);
    }

    function cancelOffer(address nftAddress, uint256 tokenId) external nonReentrant {
        Offer storage offer = offers[nftAddress][tokenId][msg.sender];
        require(offer.active, "No active offer");
        
        uint256 amount = offer.price;
        delete offers[nftAddress][tokenId][msg.sender];
        
        payable(msg.sender).transfer(amount);
        emit OfferCanceled(msg.sender, nftAddress, tokenId);
    }

    function acceptOffer(address nftAddress, uint256 tokenId, address offerer) external nonReentrant {
        IERC721 nft = IERC721(nftAddress);
        require(nft.ownerOf(tokenId) == msg.sender, "Not owner");
        
        Offer storage offer = offers[nftAddress][tokenId][offerer];
        require(offer.active, "No active offer");
        
        uint256 amount = offer.price;
        delete offers[nftAddress][tokenId][offerer];
        delete listings[nftAddress][tokenId];
        
        // Transfer NFT
        nft.safeTransferFrom(msg.sender, offerer, tokenId);
        
        // Pay seller
        payable(msg.sender).transfer(amount);
        
        emit OfferAccepted(msg.sender, offerer, nftAddress, tokenId, amount);
    }
}
