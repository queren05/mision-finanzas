"""crea «Caudal Revolut.shortcut»: llega un aviso de Revolut y lo manda al servidor de casa"""
import plistlib, sys

URL = "http://100.99.241.98:8790/caudal/aviso"
RED, SI = "6F0E8C52-2B1B-4B7E-9A0D-6B0C6B3F1A01", "6F0E8C52-2B1B-4B7E-9A0D-6B0C6B3F1A02"

def texto(s): return {"Value": {"string": s}, "WFSerializationType": "WFTextTokenString"}
def ficha(a): return {"Value": {"string": "￼", "attachmentsByRange": {"{0, 1}": a}}, "WFSerializationType": "WFTextTokenString"}
def aviso(p): return ficha({"Type": "TriggerOutput", "TriggerIdentifier": "WFNotificationTrigger",
                            "Aggrandizements": [{"Type": "WFPropertyVariableAggrandizement", "PropertyName": p}]})
SALIDA = {"Type": "ActionOutput", "OutputName": "Contents of URL", "OutputUUID": RED}

campos = [{"WFItemType": 0, "WFKey": texto(k), "WFValue": aviso(p)} for k, p in (("titulo", "Title"), ("subtitulo", "Subtitle"), ("mensaje", "Body"))]
atajo = {
    "WFWorkflowTriggers": [{"WFTriggerIdentifier": "WFNotificationTrigger", "WFTriggerUUID": "6F0E8C52-2B1B-4B7E-9A0D-6B0C6B3F1A03",
        "WFTriggerSerializedParameters": {"SelectedApps": [{"BundleIdentifier": "com.revolut.revolut", "Name": "Revolut", "TeamIdentifier": "QUZEZSEARC"}]}}],
    "WFWorkflowMinimumClientVersionString": "900", "WFWorkflowMinimumClientVersion": 900, "WFWorkflowClientVersion": "5114.0.8.3",
    "WFWorkflowIcon": {"WFWorkflowIconStartColor": 255, "WFWorkflowIconGlyphNumber": 61440},
    "WFWorkflowActions": [
        {"WFWorkflowActionIdentifier": "is.workflow.actions.downloadurl", "WFWorkflowActionParameters": {
            "UUID": RED, "WFURL": URL, "WFHTTPMethod": "POST", "WFHTTPBodyType": "JSON", "ShowHeaders": False,
            "WFJSONValues": {"Value": {"WFDictionaryFieldValueItems": campos}, "WFSerializationType": "WFDictionaryFieldValue"}}},
        # solo avisa si ha apuntado algo o no lo ha entendido
        {"WFWorkflowActionIdentifier": "is.workflow.actions.conditional", "WFWorkflowActionParameters": {
            "GroupingIdentifier": SI, "WFControlFlowMode": 0, "WFCondition": 99, "WFConditionalActionString": "Caudal",
            "WFInput": {"Type": "Variable", "Variable": {"Value": SALIDA, "WFSerializationType": "WFTextTokenAttachment"}}}},
        {"WFWorkflowActionIdentifier": "is.workflow.actions.notification", "WFWorkflowActionParameters": {"WFNotificationActionBody": ficha(SALIDA), "WFNotificationActionSound": False}},
        {"WFWorkflowActionIdentifier": "is.workflow.actions.conditional", "WFWorkflowActionParameters": {"GroupingIdentifier": SI, "WFControlFlowMode": 2}},
    ],
    "WFWorkflowHasOutputFallback": False, "WFWorkflowOutputContentItemClasses": [], "WFWorkflowInputContentItemClasses": ["WFStringContentItem"],
    "WFWorkflowImportQuestions": [], "WFWorkflowTypes": [], "WFQuickActionSurfaces": [], "WFWorkflowHasShortcutInputVariables": False,
}
plistlib.dump(atajo, open(sys.argv[1], "wb"), fmt=plistlib.FMT_BINARY)
