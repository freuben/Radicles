+ Collection {

	rejectSame {
		this.do({|item|
			var array;
			array = this.indicesOfEqual(item);
			if(array.size > 1, {
				array.copyRange(1, array.size-1).do({|item,index|
					this.removeAt(item-index);
				});
			});
		});
	}

	busFunc {
		var args, brak1, brak2;
		if(this.size > 1, {
			brak1 = "["; brak2 = "].sum" ;
		}, {
			brak1 = ""; brak2 = "";
		});
		args = "{arg ";
		//each sender's level moves as a steady fader move, like a strip's
		//volume (Assemblage:addTrack): volTrack2 is track 2's level, rampTrack2
		//the time of the move under way, lagTrack2 the send's own time for
		//typed values (sndlag). Named by the sender (5b piece 7, 10 Dec 2026):
		//a sender keeps its names when another one leaves.
		this.do{|item|
			var vol = Assemblage.sendControl(\vol, item), lag = Assemblage.sendControl(\lag, item),
			ramp = Assemblage.sendControl(\ramp, item);
			args = args ++ vol ++ " = -inf, " ++ lag ++ " = 0.05, " ++ ramp ++ " = 0.05, " };
		args = args.replaceAt(";", args.size-2);
		args = args ++ brak1;
		this.do{|item|
			args = args ++ ("Ndef.ar(" ++ item.key.cs ++ ", " ++
				item.numChannels ++ ")*(VarLag.kr((" ++ Assemblage.sendControl(\vol, item)
				++ ".dbamp / 6.dbamp).sqrt, " ++ Assemblage.sendControl(\ramp, item)
				++ ".max(ControlDur.ir), warp: \\lin).squared * 6.dbamp), ";);
		};
		args = args.replaceAt(";", args.size-2);
		args= args ++ brak2 ++ "};"
		^args.interpret;
	}

}

+ ArrayedCollection {

	removeAtAll {arg indexArr;
		var count = 0, removeItem;
		indexArr.do{|item|
			removeItem = item - count;
			this.removeAt(removeItem);
			count = count + 1;
		};
	}

}

