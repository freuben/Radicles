+ Function {

	patternToPdef {
		var cs, patType, argNames, part2, part1, fcs;
		cs = this.cs;
		part2 = cs.copyRange(cs.find("Pbind"), cs.size);
		part1 = cs.copyRange(0, cs.find("Pbind")-1);
		argNames = this.argNames;
		patType = Pseq;
		argNames.do{|item|
			var string;
			string = ("Pdefn('" ++ argNames[0] ++ "_" ++ item ++ "', " ++ patType.asString ++ "(" ++
				item ++ ", inf))").asString;
			part2 = part2.replace(item.asString, string);
		};
		fcs = part1 ++ "Pdef(key).quant = quant;" ++ 10.asAscii ++ "Pdef(key, " ++ part2;
		fcs = fcs.replace("}", ");}");
		^fcs.interpret;
	}

	toSynthDef {arg key=\bla, post=true;
		var arr, arr2, string, string2, synthDef;
		this.argNames.do{|item| arr = arr.add(item) };
		string = arr.asString.replace("[", "").replace("]", "");
		arr.do{|item, index| arr2 = arr2.add(item ++ "=" ++ this.defaultArgs[index].cs) };
		string2 = arr2.asString.replace("[", "").replace("]", "");
		synthDef = "SynthDef(" ++ key.cs ++ ", {arg out=0," ++ string2 ++ "; var output;" ++
		10.asAscii ++ "output = Out.ar(out, " ++ this.cs ++ ".(" ++ string ++ "))});";
		if(post, {synthDef.postln});
		^synthDef.interpret;
	}

	// a unit's definition with its `->` specs, as the plain function and the
	// specs: [function, [[argName, spec, (function)], ...]]. Only the argument
	// list is read, bracket by bracket (strings, symbols, characters and
	// comments skipped), so a spec ends where its argument ends, not at the
	// first `]`, and each spec goes to the argument it follows; an argument
	// without one has no entry. The plain function is the definition's text
	// with each `->` and its spec taken out, nothing else (the spacing the
	// SynthFiles copies have always had).
	spec {
		var string, found, newString, specArr;
		string = this.cs;
		if(string.includesString("->").not, { ^[this, nil] });
		found = this.prSpecFind(string);
		newString = string;
		found.reverseDo{|item|
			newString = newString.copyRange(0, item[1] - 1) ++
			newString.copyRange(item[2] + 1, newString.size - 1);
		};
		specArr = found.collect{|item|
			[item[0], string.copyRange(item[1] + 2, item[2]).interpret]
		}.select{|item| item[1].isKindOf(Array) }.collect{|item|
			var func, specs;
			func = item[1].select{|it| it.isFunction };
			specs = item[1].reject{|it| it.isFunction };
			if(func[0].isNil, { [item[0], specs] }, { [item[0], specs, func[0]] });
		};
		^[newString.interpret, specArr];
	}

	// the `->` specs of the argument list of a function's text, in order:
	// [argName, index of `->`, index of the spec's last character]
	prSpecFind {arg string;
		var i, size, end, depth, found, name, arrow, lastCode, close, skip, isIdent;
		size = string.size;
		found = [];
		isIdent = {|ch| ch.notNil and: { ch.isAlphaNum or: { ch == $_ } } };
		// past a comment, string, symbol or character starting at j, or nil
		skip = {|j|
			var ch = string[j], next = string[j + 1], level, k;
			case
			{ ch == $/ and: { next == $/ } } {
				k = string.find("\n", offset: j);
				k ?? { size }
			}
			{ ch == $/ and: { next == $* } } {
				level = 1; k = j + 2;
				while { k < size and: { level > 0 } } {
					case
					{ string[k] == $/ and: { string[k + 1] == $* } } { level = level + 1; k = k + 2 }
					{ string[k] == $* and: { string[k + 1] == $/ } } { level = level - 1; k = k + 2 }
					{ k = k + 1 };
				};
				k
			}
			{ ch == $" or: { ch == $' } } {
				k = j + 1;
				while { k < size and: { string[k] != ch } } {
					if(string[k] == $\\, { k = k + 2 }, { k = k + 1 });
				};
				k + 1
			}
			{ ch == $$ } { if(next == $\\, { j + 3 }, { j + 2 }) }
			{ nil };
		};
		// the start of the argument list
		i = string.find("{");
		if(i.isNil, { ^found });
		i = i + 1;
		while { i < size and: { string[i].isSpace or: { skip.(i).notNil } } } {
			i = skip.(i) ?? { i + 1 };
		};
		case
		{ string.copyRange(i, i + 2) == "arg" and: { isIdent.(string[i + 3]).not } } {
			close = $;; i = i + 3;
		}
		{ string[i] == $| } { close = $|; i = i + 1 }
		{ ^found };
		depth = 0;
		end = false;
		while { i < size and: { end.not } } {
			var ch = string[i], after = skip.(i);
			case
			{ after.notNil } {
				if(string[i] != $/, { lastCode = after - 1 });
				i = after;
			}
			{ depth == 0 and: { ch == $, or: { ch == close } or: { "}])".includes(ch) } } } {
				if(arrow.notNil and: { name.notNil }, {
					found = found.add([name.asSymbol, arrow, lastCode]);
				});
				name = nil; arrow = nil;
				if(ch != $,, { end = true });
				i = i + 1;
			}
			{ depth == 0 and: { ch == $- } and: { string[i + 1] == $> } } {
				arrow = i; i = i + 2;
			}
			{ depth == 0 and: { name.isNil } and: { ch.isAlpha or: { ch == $_ } } } {
				name = i;
				while { isIdent.(string[i]) } { i = i + 1 };
				name = string.copyRange(name, i - 1);
				lastCode = i - 1;
			}
			{
				case
				{ "([{".includes(ch) } { depth = depth + 1 }
				{ ")]}".includes(ch) } { depth = depth - 1 };
				if(ch.isSpace.not, { lastCode = i });
				i = i + 1;
			};
		};
		^found;
	}

	specFunc {
		^this.spec[0];
	}

	specArr {
		^this.spec[1];
	}

	filterFunc {arg ndefin, audio=true;
		var out, string, funcCS, ndefout;
		string = 92.asAscii ++ "in";
		funcCS = this.cs;
		if(funcCS.find(string ++ "1").isNil, {
			if(ndefin.isArray.not, {
				if(audio, {
					ndefout = "Ndef.ar(" ++ ndefin.key.cs ++ ", " ++ ndefin.numChannels ++ ")";
				});
				out = funcCS.replace(string, ndefout );
			}, {
				if(audio, {
					ndefout = ndefin.collect({|item|
						"Ndef.ar(" ++ item.key.cs ++ ", " ++ item.numChannels ++ ")";
					});
				}, {ndefout = ndefin});
				out = funcCS.replace(string, ndefout.cs.replace("\"", "") ++ ".sum" );
			});
		}, {
			if(ndefin.isArray, {
				out = funcCS;
				if(audio, {
					ndefout = ndefin.collect({|item|
						"Ndef.ar(" ++ item.key.cs ++ ", " ++ item.numChannels ++ ")";
					});
				}, {ndefout = ndefin});
				ndefout.do{|item, index|
					out = out.replace(string ++ (index+1).cs, item );
				};
			}, {
				"incorrect input, should be an array of ndefs".radwarn;
			});
		});
		^out.interpret;
	}

}