import { expect } from "chai";
import { ethers } from "hardhat";

describe("ChainToken", () => {
  it("mints the initial supply to the owner", async () => {
    const [owner] = await ethers.getSigners();
    const Token = await ethers.getContractFactory("ChainToken");
    const token = await Token.deploy(owner.address, 1_000_000n);
    await token.waitForDeployment();

    expect(await token.balanceOf(owner.address)).to.equal(1_000_000n);
  });
});
