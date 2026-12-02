import pandas as pd
from openpyxl import load_workbook, Workbook
from openpyxl.styles import Font, PatternFill

# Load the input file using openpyxl to access cell styles
input_file = r"C:\Users\vayun\Downloads\Complex IV Final Hits (5).xlsx"
output_file = r"C:\Users\vayun\Downloads\Complex IV Organized Final Hits.xlsx"

# Load the workbook and worksheet using openpyxl
wb = load_workbook(input_file)
ws = wb.active

# Load the data into a pandas DataFrame
df = pd.read_excel(input_file)

# The order you want the second column to follow
desired_order = [
    "Homo sapiens", "Danio rerio", "Xenopus tropicalis", "Gallus gallus", "Mus musculus",
    "Caenorhabditis elegans", "Drosophila melanogaster", "Branchiostoma floridae", 
    "Nematostella vectensis", "Trichoplax adhaerens", "Strongylocentrotus purpuratus",
    "Ciona intestinalis", "Calanus glacialis", "Caligus rogercresseyi", "Capitella teleta", 
    "Trichoplax sp H2", "Mnemiopsis leidyi", "Oscarella pearsei", "Amphimedon queenslandica", 
    "Monosiga brevicollis", "Capsaspora owczarzaki", "Sphaeroforma arctica", 
    "Salpingoeca rosetta", "Salpingoeca dolichothecata", "Creolimax fragrantissima", 
    "Diaphanoeca grandis", "Codosiga hollandica", "Salpingoeca kvevrii", "Amoebidium parasiticum", 
    "Ichthyophonus hoferi", "Sphaerothecum destruens", "Corallochytrium limacisporum", 
    "Syssomonas multiformis", "Schizosaccharomyces pombe", "Saccharomyces cerevisiae", 
    "Neurospora crassa", "Cryptococcus neoformans", "Ustilago maydis", 
    "Batrachochytrium dendrobatidis", "Nosema ceranae", "Encephalitozoon cuniculi", 
    "Piromyces sp E2", "Spizellomyces punctatus", "Rhizophagus irregularis", 
    "Coemansia reversa", "Conidiobolus coronatus", "Rozella allomycis", "Allomyces macrogynus", 
    "Rhizopus delemar", "Paraphelidium tribonemae", "Fonticula alba", "Parvularia atlantis", 
    "Ancyromonas sigmoides", "Nutomonas longa", "Fabomonas tropica", "Diphylleia rotans", 
    "Mantamonas plastica", "Rigifila ramosa", "Acanthamoeba castellanii", 
    "Dracoamoeba jomungandri", "Filamoeba sp ATCC50430", "Vermamoeba vermiformis", 
    "Mastigamoeba balamuthi", "Arcella intermedia", "Dictyostelium discoideum", 
    "Entamoeba histolytica", "Amoeba proteus", "Thecamonas trahens", "Apusomonadida sp AF-17", 
    "Porphyra purpurea", "Eucheuma denticulatum", "Madagascaria erythrocladioides", 
    "Porphyridium aerugineum", "Rhodosorus marinus", "Bangiopsis sp CCMP1999", 
    "Cyanidioschyzon merolae", "Galdieria sulphuraria", "Chondrus crispus", 
    "Gracilariopsis chorda", "Volvox carteri", "Chlamydomonas reinhardtii", 
    "Chlorella variabilis", "Nephroselmis pyriformis", "Ostreococcus tauri", 
    "Micromonas pusilla", "Prasinococcus capsulatus", "Prasinoderma coloniale", 
    "Coleochaete scutata", "Marchantia polymorpha", "Arabidopsis thaliana", 
    "Amborella trichopoda", "Populus trichocarpa", "Selaginella moellendorffii", 
    "Klebsormidium nitens", "Cyanophora paradoxa", "Gloeochaete wittrockiana", 
    "Rhodelphis limneticus", "Rhodelphis marinus", "Geminigera cryophila", 
    "Baffinella frigidus", "Cryptomonas curvata", "Goniomonas avonlea", "Goniomonas pacifica", 
    "Guillardia theta", "Palpitomonas bilix", "Telonema subtile", "Telonema sp P-2", 
    "Ancoracysta twista", "Acanthocystis sp HF-20", "Pterocystis sp 00344", 
    "Choanocystis sp HF-7", "Raphidiophrys heterophryoidea", "Diacronema sp CCMP2436", 
    "Gephyrocapsa oceanica", "Phaeocystis rex", "Chrysochromulina tobinii", 
    "Emiliania huxleyi", "Prymnesium parvum", "Sterkiella histriomuscorum", 
    "Paramecium tetraurelia", "Tetrahymena thermophila", "Oxytricha trifallax", 
    "Protocruzia adherens", "Toxoplasma gondii", "Cryptosporidium parvum", 
    "Plasmodium falciparum", "Theileria parva", "Gregarina niphandrodes", 
    "Cryptosporidium muris", "Chromera velia", "Vitrella brassicaformis", 
    "Hematodinium sp SG-2012", "Symbiodinium sp Y106", "Oxyrrhis marina", 
    "Colponemidia sp Colp-10", "Colponemidia sp Colp-15", "Colponema vietnamica", 
    "Perkinsus marinus", "Lapot gusevi", "Paulinella chromatophora", "Mataza sp D1", 
    "Plasmodiophora brassicae", "Leptophrys vorax", "Paulinella micropora", 
    "Brevimastigomonas motovehiculus", "Bigelowiella natans", "Reticulomyxa filosa", 
    "Nonionella stella", "Haloplacidia sp CaronLabIsolate", "Bicosoecida sp ms1", 
    "Blastocystis sp", "Aplanochytrium stocchinoi", "Hondaea fermentalgiana", 
    "Chattonella subsalsa", "Hyaloperonospora arabidopsidis", "Phytophthora infestans", 
    "Phytopythium vexans", "Plasmopara halstedii", "Saprolegnia diclina", 
    "MAST-03A sp MAST-3A-sp1", "MAST-04A sp MAST-4A-sp1", "MAST-04C sp MAST-4C-sp1", 
    "Aurantiochytrium limacinum", "Aureococcus anophagefferens", "Thalassiosira pseudonana", 
    "Phaeodactylum tricornutum", "Phytophthora sojae", "Ectocarpus siliculosus", 
    "Cafeteria burkhardae", "Halocafeteria seosinensis", "Lenisia limosa", 
    "Pygsuia biforma", "Carpediemonas membranifera", "Dysnectes brevis", 
    "Kipferlia bialata", "Giardia intestinalis", "Anaeramoeba flamelloides", 
    "Anaeramoeba ignava", "Paratrimastix pyriformis", "Monocercomonoides exilis", 
    "Trimastix marina", "Barthelona sp PAP020", "Neovahlkampfia damariscottae", 
    "Naegleria gruberi", "Pharyngomonas kirbyi", "Percolomonas sp WS", 
    "Andalucia godoyi", "Stygiella incarcerata", "Trichomonas vaginalis", 
    "Tritrichomonas foetus", "Rhynchopus humris", "Sulcionema specki", 
    "Hemistasia phaeocysticola", "Entosiphon sulcatum", "Euglena gracilis", 
    "Euglena longa", "Neobodo designis", "Bodo saltans", "Leishmania infantum", 
    "Leishmania major", "Trypanosoma brucei", "Trypanosoma cruzi", 
    "Angomonas deanei", "Perkinsela sp CCAP1560-4"
]

# Sort the DataFrame based on the desired order of the second column
df["Order"] = df.iloc[:, 1].apply(lambda x: desired_order.index(x) if x in desired_order else float("inf"))
df_sorted = df.sort_values(by="Order").drop(columns=["Order"])

# Create a new workbook to save the sorted data with font and fill colors
new_wb = Workbook()
new_ws = new_wb.active

# Write the header row
for col_num, header in enumerate(df.columns, 1):
    new_ws.cell(row=1, column=col_num, value=header)

# Write the data rows with font and fill colors
for row_num, (index, row) in enumerate(df_sorted.iterrows(), 2):
    for col_num, value in enumerate(row, 1):
        cell = new_ws.cell(row=row_num, column=col_num, value=value)
        original_cell = ws.cell(row=index + 2, column=col_num)  # Offset by 2 to match Excel index

        # Copy font properties
        cell.font = Font(
            name=original_cell.font.name,
            size=original_cell.font.size,
            bold=original_cell.font.bold,
            italic=original_cell.font.italic,
            vertAlign=original_cell.font.vertAlign,
            underline=original_cell.font.underline,
            strike=original_cell.font.strike,
            color=original_cell.font.color
        )

        # Copy fill properties
        if original_cell.fill and original_cell.fill.start_color:
            cell.fill = PatternFill(
                start_color=original_cell.fill.start_color.rgb,
                end_color=original_cell.fill.start_color.rgb,
                fill_type=original_cell.fill.fill_type
            )

# Save the organized and color-coded data to a new Excel file
new_wb.save(output_file)

print(f"Organized spreadsheet with font and fill colors saved as {output_file}")
