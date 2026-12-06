"""Rebuild docs/victoria/index.html of the repo from the victory guide artifact.

The repo page is the whole artifact (title, styles and body) inside the
HTML skeleton of docs/index.html (doctype, head, charset, viewport and
reset). Icons and blueprints live one folder up, in docs/icons and docs/bp.
The claude.ai viewport meta is left out.
Usage: python -I sync_victoria.py <artifact.html> <repo>/docs
"""
import os
import sys

a = open(sys.argv[1]).read()
docs = sys.argv[2]
main = open(os.path.join(docs, 'index.html')).read()
skeleton = main[:main.index('<title>')]
body = a.replace('<meta name="claude:viewport-fit-sides" content="cover">\n', '')
body = body.replace('src="icons/', 'src="../icons/').replace("'icons/", "'../icons/")
body = body.replace("fetch('bp/", "fetch('../bp/").replace('href="bp/', 'href="../bp/')
end = body.index('</style>') + len('</style>')
new = skeleton + body[:end] + '\n</head>\n<body>' + body[end:].rstrip('\n') + '\n</body>\n</html>\n'
os.makedirs(os.path.join(docs, 'victoria'), exist_ok=True)
open(os.path.join(docs, 'victoria', 'index.html'), 'w').write(new)
print('written', os.path.join(docs, 'victoria', 'index.html'), len(new))
