"use client";

import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const MP_ADDRESS = "0xEAB24347Fc24490aA84624E4fD181db3A5Bbf980";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const { data: totalSales } = useScaffoldReadContract({ contractName: "CLAWDMarketplace", functionName: "totalSales" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDMarketplace", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, MP_ADDRESS] });
  const { writeContractAsync: writeMP } = useScaffoldWriteContract("CLAWDMarketplace");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: listEvents } = useScaffoldEventHistory({ contractName: "CLAWDMarketplace", eventName: "Listed", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("100000", 18);

  const listings = (listEvents || []).map(e => ({
    id: Number((e.args as any).id || 0), seller: (e.args as any).seller,
    title: (e.args as any).title || "", price: (e.args as any).price || 0n,
    stock: Number((e.args as any).stock || 0),
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🛒</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Marketplace</h2>
          <p className="opacity-60">Buy and sell with CLAWD. 5% burned per sale.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold">{totalSales?.toString() || "0"}</p><p className="text-xs opacity-60">Sales</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && needsApproval && <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [MP_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>}
        {listings.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">🛒</p><p>No listings yet.</p></div>
        ) : (
          <div className="space-y-3">{listings.map(l => (
            <div key={l.id} className="bg-base-200 rounded-xl p-4">
              <p className="font-bold mb-1">{l.title}</p>
              <div className="flex justify-between items-center">
                <span className="text-primary font-bold">{formatClawd(l.price)} CLAWD</span>
                <Address address={l.seller} />
              </div>
              {address && !needsApproval && <button className="btn btn-primary btn-sm mt-2" onClick={async () => { try { await writeMP({ functionName: "buy", args: [BigInt(l.id)] }); } catch {} }}>Buy</button>}
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
