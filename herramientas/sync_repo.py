"""Rebuild docs/index.html of the repo from the artifact source.

The repo page is the whole artifact (title, styles and body) with
three known differences: the Patreon sentence, browser downloads
instead of the claude.ai downloads capability, and a full HTML
skeleton (doctype, head, charset, viewport and reset), taken from
the current repo page. The claude.ai viewport meta is left out.
Usage: python -I sync_repo.py <artifact.html> <repo>/docs/index.html
"""
import sys

LEDE_A = 'Quien tenga acceso a esta página puede copiar los blueprints de pago de Nilaus.'
LEDE_D = 'Los libros originales son de Nilaus, publicados para sus mecenas de Patreon.'
DL_A = """let dl = null;
if (window.claude && window.claude.use) window.claude.use('downloads').then(d => {
  if (!d) return; dl = d;
  document.querySelectorAll('button[data-a="save"]').forEach(x => x.hidden = false);
}).catch(() => {});"""
DL_D = """const dl = {save: async ({filename, data}) => {
  const u = URL.createObjectURL(new Blob([data], {type: 'text/plain'}));
  const a = document.createElement('a'); a.href = u; a.download = filename; document.body.appendChild(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(u), 1000);
}};
document.querySelectorAll('button[data-a="save"]').forEach(x => x.hidden = false);"""

a = open(sys.argv[1]).read()
d = open(sys.argv[2]).read()
assert a.count(LEDE_A) == 1 and a.count(DL_A) == 1, (a.count(LEDE_A), a.count(DL_A))
body = a.replace(LEDE_A, LEDE_D).replace(DL_A, DL_D)
assert d.rstrip().endswith('</html>')
VIEWPORT_A = '<meta name="claude:viewport-fit-sides" content="cover">\n'
body = body.replace(VIEWPORT_A, '')
skeleton = d[:d.index('<title>')]
end = body.index('</style>') + len('</style>')
new = skeleton + body[:end] + '\n</head>\n<body>' + body[end:].rstrip('\n') + '\n</body>\n</html>\n'
open(sys.argv[2], 'w').write(new)
