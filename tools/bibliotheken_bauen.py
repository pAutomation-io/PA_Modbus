# -*- coding: utf-8 -*-
"""Baut PA_Modbus, PA_Modbus_Romutec und PA_Modbus_Devices aus den ST-Dateien neu, installiert und prueft sie.

Aufruf in CODESYS (Tools > Skripting) oder ohne Oberflaeche:
    CODESYS.exe --profile="..." --noUI --runscript="...\\tools\\bibliotheken_bauen.py"

Ausgangspunkt ist je Bibliothek eine Kopie der bisherigen .library aus basis/ (selbst anlegen, PA_Modbus,
PA_Modbus_Romutec und PA_Modbus_Devices hineinkopieren). Vorhandene Objekte werden am Namen
erkannt und bekommen den neuen Text, fehlende werden angelegt, geloescht wird nichts. Ergebnis: ausgabe/ und
ausgabe/ergebnis.txt. Installiert wird nur, was ohne Fehler uebersetzt, neben den vorhandenen Versionen.
Mit normalem Python gestartet prueft das Skript nur, ob es alle Quelldateien lesen kann.
"""
from __future__ import print_function
import io, os, re, shutil, sys

HIER = os.path.dirname(os.path.abspath(globals().get('__file__') or sys.argv[0]))
WURZEL = os.path.dirname(HIER)
AUS = os.path.join(WURZEL, 'ausgabe')
LIZENZHINWEIS = u'No valid license is available.'
PAMB = u'1.2.0.0'

# Quelle: (Ordner unter src, Zielordner fuer neue Objekte)
BIBLIOTHEKEN = [
    dict(name=u'PA_Modbus', version=PAMB, pamb=False,
         quellen=[('Types', ['Types']), ('Core', ['Core']), ('Signal', ['Signal']), ('Tcp', ['Tcp']), ('Rtu', ['Rtu']), ('Slave', ['Slave']), ('Trace', ['Trace'])]),
    dict(name=u'PA_Modbus_Romutec', version=u'1.3.1.0', pamb=True, quellen=[('Devices/romutec', ['Romod'])]),
    dict(name=u'PA_Modbus_Devices', version=u'1.1.1.0', pamb=True,
         quellen=[('Devices/spluss', ['SplusS']), ('Devices/grundfos', ['Grundfos']), ('Devices/belimo', ['Belimo'])],
         kopf=u'PA_Modbus_Devices (Namespace PAMBD), benoetigt PA_Modbus (PAMB)'),
]
NAMENSRAUM = {u'PA_Modbus': u'PAMB', u'PA_Modbus_Romutec': u'PAMBR', u'PA_Modbus_Devices': u'PAMBD'}


# ---- ST-Dateien lesen ---------------------------------------------------------------------------------------------

def teile_code(zeilen):
    """Trennt die Zeilen eines Bausteins oder einer Methode in Deklaration und Anweisungen."""
    ende, kommentar, var, kopf = 0, False, False, False
    for i, zeile in enumerate(zeilen):
        z = zeile.strip()
        if kommentar:
            if u'*)' in z:
                kommentar, ende = False, i + 1
        elif var:
            if re.match(r'END_VAR\b', z):
                var, ende = False, i + 1
        elif z.startswith(u'(*') and u'*)' not in z:
            kommentar = True
        elif not z or z.startswith((u'//', u'{', u'(*')):
            continue
        elif not kopf:
            kopf, ende = True, i + 1
        elif re.match(r'VAR(_\w+)?\b', z):
            var = True
        else:
            break
    return u'\n'.join(zeilen[:ende]).strip(u'\n'), u'\n'.join(zeilen[ende:]).strip(u'\n')


def lies(pfad, kopf=None):
    with io.open(pfad, encoding='utf-8') as f:
        text = f.read().replace(u'\r', u'').lstrip(u'\ufeff')
    if kopf:
        text = re.sub(r'(?m)^(Bibliothek:\s*).*$', lambda m: m.group(1) + kopf, text, count=1)
    o = dict(name=os.path.splitext(os.path.basename(pfad))[0], art=None, rueck=None, dekl=u'', code=u'', methoden=[])
    if re.search(r'(?m)^TYPE\b', text):
        o.update(art='struct' if re.search(r'(?m)^STRUCT\b', text) else 'enum', dekl=text.strip())
        return o
    k = re.search(r'(?m)^(FUNCTION_BLOCK|FUNCTION|PROGRAM|INTERFACE)\s+(?:ABSTRACT\s+|FINAL\s+)?(\w+)(?:\s*:\s*([^;\n]+?))?', text)
    if not k:
        o.update(art='gvl', dekl=text.strip())
        return o
    if k.group(2) != o['name']:
        raise ValueError('Dateiname und Baustein verschieden: ' + pfad)
    o['art'] = {'FUNCTION_BLOCK': 'fb', 'FUNCTION': 'fun', 'PROGRAM': 'prg', 'INTERFACE': 'itf'}[k.group(1)]
    if o['art'] == 'fun':
        o['rueck'] = re.search(r'(?m)^FUNCTION\s+\w+\s*:\s*(.+?)\s*(?://.*)?$', text).group(1)
    rumpf, methode, vor = [], None, []
    for zeile in text.split(u'\n'):
        z = zeile.strip()
        if methode is not None:
            if re.match(r'END_(METHOD|PROPERTY)\b', z):
                o['methoden'].append(methode)
                methode = None
            else:
                methode['zeilen'].append(zeile)
            continue
        m = re.match(r'(METHOD|PROPERTY_GET)\s+((?:(?:PUBLIC|PRIVATE|PROTECTED|INTERNAL|FINAL|ABSTRACT)\s+)*)(\w+)\s*(?::\s*(.+?))?\s*(?://.*)?$', z)
        if m:
            vor = []       # Kommentar und Attribute direkt ueber der Methode gehoeren zu ihr
            while rumpf and re.match(r'\s*(//|\{)', rumpf[-1]):
                vor.insert(0, rumpf.pop())
            methode = dict(art=m.group(1), name=m.group(3), rueck=m.group(4), zeilen=vor + [zeile])
        elif not re.match(r'END_(FUNCTION_BLOCK|FUNCTION|PROGRAM|INTERFACE)\b', z):
            rumpf.append(zeile)
    if methode is not None:
        raise ValueError('Methode ohne Ende: %s %s' % (pfad, methode['name']))
    o['dekl'], o['code'] = teile_code(rumpf)
    for m in o['methoden']:
        m['dekl'], m['code'] = teile_code(m['zeilen'])
    return o


def lies_ordner(pfad, kopf=None):
    return [lies(os.path.join(pfad, d), kopf) for d in sorted(os.listdir(pfad)) if d.endswith('.st')]


def quelle(rel):
    return os.path.join(WURZEL, 'src', *rel.split('/'))


# ---- CODESYS ------------------------------------------------------------------------------------------------------

ZEILEN = []


def log(text):
    ZEILEN.append(u'%s' % text)
    try:
        print(text)
    except Exception:
        print(repr(text))
    with io.open(os.path.join(AUS, 'ergebnis.txt'), 'w', encoding='utf-8') as f:
        f.write(u'\n'.join(ZEILEN) + u'\n')


def leeren():
    for k in system.get_message_categories(True):
        system.clear_messages(k)


def meldungen():
    fehler = warnungen = 0
    for k in system.get_message_categories(True):
        for m in system.get_message_objects(k):
            art = str(m.severity)
            if m.text == LIZENZHINWEIS or ('Error' not in art and 'Warning' not in art):
                continue
            if 'Error' in art:
                fehler += 1
            else:
                warnungen += 1
            try:
                stelle = u'%s %s' % (m.object.get_name(), m.position_text)
            except Exception:
                stelle = u''
            log(u'  %s: %s  %s' % (art, stelle, m.text))
    return fehler, warnungen


def ordner_holen(eltern, namen):
    for name in namen:
        treffer = [k for k in eltern.get_children(False) if k.get_name() == name]
        if not treffer:
            eltern.create_folder(name)
            treffer = [k for k in eltern.get_children(False) if k.get_name() == name]
        eltern = treffer[0]
    return eltern


def kind_holen(obj, name):
    for k in obj.get_children(False):
        if k.get_name() == name:
            return k
        if not getattr(k, 'has_textual_declaration', False):      # Unterordner im Baustein
            t = kind_holen(k, name)
            if t is not None:
                return t
    return None


def text_setzen(ziel, dekl, code=None):
    ziel.textual_declaration.replace(dekl)
    if code is not None:
        ziel.textual_implementation.replace(code)


def alle_objekte(eltern, liste=None):
    """Bausteine, Typen und GVLs nach Namen. Methoden usw. innerhalb der Bausteine zaehlen nicht."""
    liste = {} if liste is None else liste
    for k in eltern.get_children(False):
        if getattr(k, 'has_textual_declaration', False):
            liste[k.get_name()] = k
        else:
            alle_objekte(k, liste)
    return liste


def objekt_setzen(eltern, o, da):
    art, ziel = o['art'], da.get(o['name'])
    neu = ziel is None
    if neu:
        if art == 'gvl':
            ziel = eltern.create_gvl(o['name'])
        elif art in ('struct', 'enum'):
            ziel = eltern.create_dut(o['name'], DutType.Enumeration if art == 'enum' else DutType.Structure)
        elif art == 'itf':
            ziel = eltern.create_interface(o['name'])
        elif art == 'fun':
            ziel = eltern.create_pou(name=o['name'], type=PouType.Function, return_type=o['rueck'])
        else:
            ziel = eltern.create_pou(name=o['name'], type=PouType.FunctionBlock if art == 'fb' else PouType.Program)
    text_setzen(ziel, o['dekl'], o['code'] if art in ('fb', 'fun', 'prg') else None)
    for m in o['methoden']:
        kind = kind_holen(ziel, m['name'])
        if m['art'] == 'PROPERTY_GET':
            if kind is None:
                kind = ziel.create_property(m['name'], m['rueck'])
                for a in kind.get_children(False):
                    if a.get_name().lower() != 'get':
                        a.remove()
            if art != 'itf':
                for a in kind.get_children(False):
                    if a.get_name().lower() == 'get':
                        a.textual_implementation.replace(m['code'])
            continue
        if kind is None:
            kind = ziel.create_method(m['name'], m['rueck'])
        text_setzen(kind, m['dekl'], None if art == 'itf' else m['code'])
    return neu


def lib_suchen(name, version):
    for lib in librarymanager.get_all_libraries(True):
        if lib.title == name and str(lib.version) == version:
            return lib.displayname
    raise ValueError('%s %s ist nicht installiert' % (name, version))


def lib_einbinden(verwalter, voll, namensraum=None, qualifiziert=True):
    kurz = voll.split(u',')[0]
    for r in list(verwalter.references):
        # auch Platzhalter entfernen, die auf diese Bibliothek zeigen, z. B. den namenlosen "#" in PA_Modbus_Devices 1.0.0.0
        ziel = (r.default_resolution or u'') if r.is_placeholder else u''
        if kurz in (r.name.lstrip(u'#').split(u',')[0], ziel.split(u',')[0]):
            verwalter.remove_library(r.name)
    verwalter.add_library(voll)
    for r in verwalter.references:
        if r.name.lstrip(u'#') == voll:
            r.qualified_only = qualifiziert
            if namensraum:
                r.namespace = namensraum
            return
    raise ValueError('Bibliothek nicht eingebunden: ' + voll)


def bibliothek_bauen(b):
    basis = os.path.join(WURZEL, 'basis', b['name'] + '.library')
    pfad = os.path.join(AUS, b['name'] + '.library')
    shutil.copyfile(basis, pfad)
    leeren()
    projekt = projects.open(pfad)
    try:
        info = projekt.get_project_info()
        log(u'%s: Basis %s' % (b['name'], info.version))
        if b['pamb']:
            lib_einbinden(projekt.get_library_manager(), lib_suchen(u'PA_Modbus', PAMB), u'PAMB')
        info.version = b['version']
        da = alle_objekte(projekt)
        namen, neue = set(), []
        for rel, ziel in b['quellen']:
            for o in lies_ordner(quelle(rel), b.get('kopf')):
                namen.add(o['name'])
                eltern = projekt
                if o['name'] not in da:
                    # neben einem vorhandenen Objekt aus demselben Quellordner anlegen, sonst im Zielordner
                    nachbarn = [da[x['name']] for x in lies_ordner(quelle(rel)) if x['name'] in da]
                    eltern = nachbarn[0].parent if nachbarn else ordner_holen(projekt, ziel)
                if objekt_setzen(eltern, o, da):
                    neue.append(o['name'])
        log(u'  %d Objekte aktualisiert, neu: %s' % (len(namen) - len(neue), u', '.join(neue) or u'-'))
        log(u'  nur in der bisherigen Bibliothek, unveraendert: %s' % (u', '.join(sorted(set(da) - namen)) or u'-'))
        log(u'  Bibliotheken: %s' % u' | '.join(projekt.get_library_manager().get_libraries(False)))
        projekt.check_all_pool_objects()
        fehler, warnungen = meldungen()
        projekt.save()
    finally:
        projekt.close()
    log(u'%s %s: %d Fehler, %d Warnungen' % (b['name'], b['version'], fehler, warnungen))
    if fehler:
        raise ValueError('Uebersetzung fehlgeschlagen: ' + b['name'])
    librarymanager.install_library(pfad, librarymanager.repositories[0], True)
    log(u'  installiert')


def alle_instanzen():
    """Programm, das jeden Geraetebaustein einmal aufruft, damit Code fuer alle erzeugt wird."""
    var, code = [], []
    for b in BIBLIOTHEKEN[1:]:
        for rel, _ in b['quellen']:
            for o in lies_ordner(quelle(rel)):
                if o['art'] == 'fb':
                    n = u'i_' + o['name']
                    var.append(u'    %s : %s.%s;' % (n, NAMENSRAUM[b['name']], o['name']))
                    code.append(n + u'();')
    return dict(name=u'PRG_AlleGeraete', art='prg', rueck=None, methoden=[],
                dekl=u'PROGRAM PRG_AlleGeraete\nVAR\n' + u'\n'.join(var) + u'\nEND_VAR', code=u'\n'.join(code))


def testquellen():
    beispiele = os.path.join(WURZEL, 'examples')
    return (lies_ordner(os.path.join(WURZEL, 'tests')) + lies_ordner(os.path.join(beispiele, 'signal'))
            + lies_ordner(os.path.join(beispiele, 'romutec')) + lies_ordner(os.path.join(beispiele, 'mitschnitt')))


def testen():
    pfad = os.path.join(AUS, 'Test_Signalaufbereitung.project')
    if os.path.exists(pfad):
        os.remove(pfad)
    leeren()
    projekt = projects.create(pfad, True)
    versionen = [d.device_id.version for d in device_repository.get_all_devices()
                 if d.device_id.type == 4096 and d.device_id.id == '0000 0004']
    versionen.sort(key=lambda v: [int(x) for x in v.split('.')])
    projekt.add('Steuerung', 4096, '0000 0004', versionen[-1])
    app = projekt.find('Application', True)[0]
    projekt.active_application = app
    verwalter = app.get_library_manager()
    lib_einbinden(verwalter, u'Standard, * (System)', qualifiziert=False)
    for b in BIBLIOTHEKEN:
        lib_einbinden(verwalter, lib_suchen(b['name'], b['version']), NAMENSRAUM[b['name']])
    for o in testquellen() + [alle_instanzen()]:
        objekt_setzen(app, o, {})
    konfig = [k for k in app.get_children(False) if k.is_task_configuration]
    konfig = konfig[0] if konfig else app.create_task_configuration()

    # 1. alles uebersetzen, jeder Baustein wird einmal aufgerufen
    def aufgabe(*programme):
        t = konfig.create_task('TestTask')
        t.interval = 't#10ms'
        for p in programme:
            t.pous.add(p)
        return t
    t = aufgabe('PRG_TestSignal', 'PRG_TestGeraete', 'PRG_AlleGeraete', 'PRG_Bsp_Signal', 'PRG_Bsp_FbmBsk', 'PRG_TestMitschnitt', 'PRG_Bsp_Mitschnitt')
    app.build()
    app.generate_code()
    fehler, warnungen = meldungen()
    log(u'Testprojekt uebersetzt: %d Fehler, %d Warnungen' % (fehler, warnungen))
    projekt.save()
    if fehler:
        projekt.close()
        return False

    # 2. in der Simulation nur die Tests, ohne Netzwerk und Schnittstellen
    t.remove()
    aufgabe('PRG_TestSignal', 'PRG_TestGeraete', 'PRG_TestMitschnitt')
    projekt.save()
    geraet = projekt.find('Steuerung', False)[0]
    geraet.set_simulation_mode(True)
    online_app = online.create_online_application(app)
    ok = True
    try:
        online_app.login(OnlineChangeOption.Never, True)
        online_app.start()
        for _ in range(40):
            system.delay(1000)
            if online_app.read_value('PRG_TestGeraete.xDone') == 'TRUE' and online_app.read_value('PRG_TestSignal.xDone') == 'TRUE' \
                    and online_app.read_value('PRG_TestMitschnitt.xDone') == 'TRUE':
                break
        for prg, n in (('PRG_TestSignal', 20), ('PRG_TestGeraete', 18), ('PRG_TestMitschnitt', 18)):
            falsch = [i for i in range(1, n + 1) if online_app.read_value('%s.axOk[%d]' % (prg, i)) != 'TRUE']
            log(u'Simulation %s: %d von %d bestanden%s' % (prg, n - len(falsch), n, u', nicht: %s' % falsch if falsch else u''))
            ok = ok and not falsch
    finally:
        online_app.logout()
        geraet.set_simulation_mode(False)
        projekt.save()
        projekt.close()
    return ok


def main():
    if not os.path.isdir(AUS):
        os.makedirs(AUS)
    ok = False
    try:
        for b in BIBLIOTHEKEN:
            bibliothek_bauen(b)
        ok = testen()
    except Exception:
        import traceback
        log(traceback.format_exc())
    log(u'ERGEBNIS: ' + (u'in Ordnung' if ok else u'FEHLER'))


def vorschau():
    for o in testquellen():
        print('%-7s %s' % (o['art'], o['name']))
    for b in BIBLIOTHEKEN:
        for rel, _ in b['quellen']:
            for o in lies_ordner(quelle(rel), b.get('kopf')):
                for t in [o] + o['methoden']:
                    rest = re.search(r'(?m)^\s*(END_(METHOD|PROPERTY|FUNCTION|FUNCTION_BLOCK|INTERFACE)|VAR(_\w+)?\s*$|METHOD\b)', t['code'])
                    if rest or (o['art'] in ('fb', 'fun', 'prg') and not t['dekl']):
                        print('PRUEFEN', o['name'], t['name'], rest and rest.group(0))
                print('%-7s %-28s %s' % (o['art'], o['name'], ', '.join(m['name'] for m in o['methoden'])))


try:
    from scriptengine import *
    IN_CODESYS = True
except ImportError:
    IN_CODESYS = False

if __name__ == '__main__':
    if IN_CODESYS:
        main()
    else:
        vorschau()
