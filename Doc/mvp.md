## Minimum Viable Product (MVP)

The initial implementation should demonstrate one complete patient investigation, from presentation through diagnosis and educational feedback.

### 1. Patient case
- One patient with carbon monoxide poisoning.
- Static patient portrait, symptoms, vital signs and medical history.
- Two or three plausible alternative diagnoses.

### 2. Patient interview
- Approximately 10–15 predefined questions.
- Branching dialogue that unlocks additional questions.
- Automatic recording of discovered evidence.

### 3. Diagnostic testing
- Three to five available tests.
- Each test has a cost and simulated turnaround time.
- Limited, flexible resource budget.

### 4. Diagnosis and treatment
- Select a diagnosis from a predefined list.
- Select supporting evidence.
- Choose appropriate interventions and preventive measures.
- Allow emergency intervention at any point.

### 5. Educational component
- One interactive, step-by-step illustration comparing normal and impaired oxygen delivery.
- A short question testing understanding of the underlying biological mechanism.

### 6. Case review
- Patient outcome.
- Explanation of the correct diagnosis.
- Identification of missed clues and unnecessary tests.
- Basic scoring for safety, reasoning, scientific understanding and efficiency.

### 7. Technical implementation
- Godot 4 with GDScript.
- Simple 2D, mouse-driven interface.
- Patient case defined in an external JSON file.
- Deterministic outcomes.
- Ability to restart the case.

### Defer until later

- Multiple patients and campaign progression.
- Patient trust and dishonesty mechanics.
- Video and audio examinations.
- Advanced neural simulations.
- Save/load functionality.
- Reputation and achievements.
- Connected patient cases.
- AI-generated conversations.

**Target playtime:** 10–15 minutes.

**Success criterion:** A player with no medical training can complete the investigation, enjoy the experience, explain what happened biologically, and express interest in investigating another patient.
