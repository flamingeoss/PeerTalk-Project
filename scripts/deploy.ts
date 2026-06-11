import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

const PeerTalkModule = buildModule("PeerTalkModule", (m) => {
  const peerTalk = m.contract("PeerTalk");
  return { peerTalk };
});

export default PeerTalkModule;
