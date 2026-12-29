import re
b=open('base.gd').read(); m=open('shoot.gd').read()
body=m[m.index('func _film_checks'):]
i=b.index('func _film_checks() -> void:'); j=b.index('\nfunc ',i+10)
open('all.gd','w').write(b[:i]+body+'\n'+b[j:])
