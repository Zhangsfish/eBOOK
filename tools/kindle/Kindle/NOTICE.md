# Kindle text decoder

This application includes a modified, text-only decoder adapted from
[foliate-js/mobi.js](https://github.com/johnfactotum/foliate-js/blob/78914aef4466eb960965702401634c2cb348e9b1/mobi.js)
by John Factotum, copyright 2022, under the MIT License. The complete upstream
license is included in the adjacent `LICENSE` file.

The upstream source is pinned to commit
`78914aef4466eb960965702401634c2cb348e9b1`; its SHA-256 is
`016526df13a9f11ee6671a8c74346e1cf41fe6bdfe50165fdcbf744f015694f3`.
The license SHA-256 is
`b621ffc351fe263bc9b09dd0bc1c9332fda9c462a3904c1e4f0b4d3236b9c28c`.

The eBOOK adaptation makes the binary parser synchronous, provides bounded
native character decoding, checks protection flags, and limits records,
decompression, dictionary recursion, indices and output. Browser rendering,
network access, resource/font loaders and DRM algorithms are not included.
Only unprotected reflowable MOBI/KF8 text is supported. This component is from
the MIT-licensed foliate-js library, not the separate Foliate desktop app.

Original algorithms retained/adapted: PDB record layout; PalmDOC byte classes;
HUFF/CDIC dictionaries; INDX/TAGX/CNCX tables; NCX section mapping; MOBI6
pagebreak sections; KF8 skeleton and fragment reconstruction. Native HTML
extraction and book storage are separate application components.
