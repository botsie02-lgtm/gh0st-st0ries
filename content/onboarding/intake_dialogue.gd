extends RefCounted
# Validated presentation data adapted from the approved W03 editorial nodes.
# Stable node and choice IDs retained; or.route is resolved in intake.flow.gd.
const NODES = {
	"in.start": {
		"speaker": "",
		"text": "Sit at a small table in ordinary office light. A blank fictional incident form, water and pen. No real personal details requested.",
		"next": "in.hello"
	},
	"in.hello": {
		"speaker": "Anik",
		"text": "Before we begin: this is voluntary. Tell me what you noticed, not what you think I want to hear. You can leave at any time.",
		"next": "in.account"
	},
	"in.account": {
		"speaker": "",
		"text": "What would you like to describe? Choose another detail or continue.",
		"choices": [
			{
				"id": "in.c.reflection",
				"label": "The bus and its reflection moved differently.",
				"target": "in.reflection",
				"observation": "reflection"
			},
			{
				"id": "in.c.ticket",
				"label": "The ticket was blank and wet at the edge.",
				"target": "in.ticket",
				"observation": "ticket"
			},
			{
				"id": "in.c.seat",
				"label": "A bag like mine was already on a seat.",
				"target": "in.seat",
				"observation": "seat"
			},
			{
				"id": "in.c.timetable",
				"label": "An extra line appeared behind the timetable.",
				"target": "in.timetable",
				"observation": "timetable"
			},
			{
				"id": "in.c.uncertain",
				"label": "I don't know what I saw.",
				"target": "in.uncertain"
			},
			{
				"id": "in.c.private",
				"label": "I'd rather not describe it.",
				"target": "in.private"
			},
			{
				"id": "in.c.finish_account",
				"label": "Continue",
				"target": "in.scope"
			},
			{
				"id": "in.c.defer_account",
				"label": "Leave for now",
				"target": "exit.defer"
			}
		]
	},
	"in.reflection": {
		"speaker": "Anik",
		"text": "A difference between the vehicle and its reflection. I'll write that without deciding why it happened.",
		"next": "in.account"
	},
	"in.ticket": {
		"speaker": "Anik",
		"text": "A blank printed slip with a wet edge. No claim about who printed it.",
		"next": "in.account"
	},
	"in.seat": {
		"speaker": "Anik",
		"text": "A similar bag in another place. We don't know whether it was the same bag.",
		"next": "in.account"
	},
	"in.timetable": {
		"speaker": "Anik",
		"text": "An extra line behind the printed list. We don't know whether anyone else saw it.",
		"next": "in.account"
	},
	"in.uncertain": {
		"speaker": "Anik",
		"text": "You can write 'I don't know'. We have a box for it. It's just very small.",
		"next": "in.scope"
	},
	"in.private": {
		"speaker": "Anik",
		"text": "That's all right. We can leave the account blank.",
		"next": "in.scope"
	},
	"in.scope": {
		"speaker": "Nessa",
		"text": "We investigate complaints other people can't always reproduce. Some are dangerous. We're not a hospital, police service or fortune teller. We don't have a name for everything.",
		"next": "in.questions"
	},
	"in.questions": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "in.c.pay",
				"label": "What would I be paid?",
				"target": "in.pay"
			},
			{
				"id": "in.c.risk",
				"label": "Is the work dangerous?",
				"target": "in.risk"
			},
			{
				"id": "in.c.what",
				"label": "What was that bus?",
				"target": "in.what"
			},
			{
				"id": "in.c.assess",
				"label": "Continue to the practice exercises",
				"target": "as.start"
			},
			{
				"id": "in.c.skip_all",
				"label": "Skip the practice exercises",
				"target": "as.done"
			},
			{
				"id": "in.c.defer_questions",
				"label": "Leave for now",
				"target": "exit.defer"
			}
		]
	},
	"in.pay": {
		"speaker": "Nessa",
		"text": "There is a trainee role. The offer lists the starting allowance and room. You can read it before deciding.",
		"next": "in.questions"
	},
	"in.risk": {
		"speaker": "Nessa",
		"text": "Some assignments are dangerous. You can withdraw and report why. We would rather read an incomplete report than look for a missing employee.",
		"next": "in.questions"
	},
	"in.what": {
		"speaker": "Nessa",
		"text": "I don't know. I've read three accounts that disagree. Yours doesn't have to make them agree.",
		"next": "in.questions"
	},
	"as.start": {
		"speaker": "Anik",
		"text": "These are tabletop exercises. Nothing here is a live incident. No score, no hidden test. Stop or skip whenever you like.",
		"next": "as.observation"
	},
	"as.observation": {
		"speaker": "",
		"text": "TRAINING ONLY — Two printed drawings of an ordinary waiting room. The left clock has two hands; the right clock has three. This written comparison is the same information as the drawings.",
		"next": "as.obs.menu"
	},
	"as.obs.menu": {
		"speaker": "",
		"text": "What can you report from the drawings?",
		"choices": [
			{
				"id": "as.c.obs_concrete",
				"label": "The clocks have different numbers of hands.",
				"target": "as.obs.good"
			},
			{
				"id": "as.c.obs_cause",
				"label": "Someone must have changed time.",
				"target": "as.obs.cause"
			},
			{
				"id": "as.c.obs_unsure",
				"label": "I can't tell what caused it.",
				"target": "as.obs.unsure"
			},
			{
				"id": "as.c.obs_skip",
				"label": "Skip this exercise",
				"target": "as.procedure"
			},
			{
				"id": "as.c.obs_defer",
				"label": "Leave for now",
				"target": "exit.defer"
			}
		]
	},
	"as.obs.good": {
		"speaker": "Anik",
		"text": "Exactly. That's a difference you can describe without inventing a cause.",
		"next": "as.obs.next"
	},
	"as.obs.cause": {
		"speaker": "Anik",
		"text": "Perhaps. But the drawing only establishes that the hands differ. Keep cause and observation separate.",
		"next": "as.obs.next"
	},
	"as.obs.unsure": {
		"speaker": "Anik",
		"text": "Good to keep cause uncertain. You can still note that the left clock has two hands and the right has three.",
		"next": "as.obs.next"
	},
	"as.obs.next": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "as.c.obs_retry",
				"label": "Try again",
				"target": "as.observation"
			},
			{
				"id": "as.c.obs_next",
				"label": "Next exercise",
				"target": "as.procedure"
			},
			{
				"id": "as.c.obs_finish",
				"label": "Finish exercises now",
				"target": "as.done"
			}
		]
	},
	"as.procedure": {
		"speaker": "",
		"text": "TRAINING ONLY — A plain empty cardboard box. Its handling card reads: Before opening an unfamiliar training box, read its handling label or ask the clerk. This is not a live Story prop.",
		"next": "as.proc.menu"
	},
	"as.proc.menu": {
		"speaker": "",
		"text": "What would you do?",
		"choices": [
			{
				"id": "as.c.proc_read",
				"label": "Read the handling label.",
				"target": "as.proc.read"
			},
			{
				"id": "as.c.proc_ask",
				"label": "Ask the clerk first.",
				"target": "as.proc.ask"
			},
			{
				"id": "as.c.proc_open",
				"label": "Open the box without checking.",
				"target": "as.proc.open"
			},
			{
				"id": "as.c.proc_skip",
				"label": "Skip this exercise",
				"target": "as.withdrawal"
			},
			{
				"id": "as.c.proc_defer",
				"label": "Leave for now",
				"target": "exit.defer"
			}
		]
	},
	"as.proc.read": {
		"speaker": "Ivo",
		"text": "That's it. Check the instruction before you touch the object. It's cardboard today. It might not be next time.",
		"next": "as.proc.next"
	},
	"as.proc.ask": {
		"speaker": "Ivo",
		"text": "Good. Asking is allowed. Especially if the label is missing.",
		"next": "as.proc.next"
	},
	"as.proc.open": {
		"speaker": "Ivo",
		"text": "No harm done here. Next time, read the instruction first or ask me. We don't get extra pay for guessing.",
		"next": "as.proc.next"
	},
	"as.proc.next": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "as.c.proc_retry",
				"label": "Try again",
				"target": "as.procedure"
			},
			{
				"id": "as.c.proc_next",
				"label": "Next exercise",
				"target": "as.withdrawal"
			},
			{
				"id": "as.c.proc_finish",
				"label": "Finish exercises now",
				"target": "as.done"
			}
		]
	},
	"as.withdrawal": {
		"speaker": "",
		"text": "TRAINING ONLY — Printed simulation log: A hallway appears longer on the second inspection. The marked exit remains reachable. No person is reported missing.",
		"next": "as.with.menu"
	},
	"as.with.menu": {
		"speaker": "",
		"text": "How would you respond?",
		"choices": [
			{
				"id": "as.c.with_report",
				"label": "Record the change and withdraw.",
				"target": "as.with.report"
			},
			{
				"id": "as.c.with_help",
				"label": "Ask for assistance from the exit.",
				"target": "as.with.help"
			},
			{
				"id": "as.c.with_press",
				"label": "Continue deeper.",
				"target": "as.with.press"
			},
			{
				"id": "as.c.with_skip",
				"label": "Skip this exercise",
				"target": "as.done"
			},
			{
				"id": "as.c.with_defer",
				"label": "Leave for now",
				"target": "exit.defer"
			}
		]
	},
	"as.with.report": {
		"speaker": "Tamsin",
		"text": "A clean withdrawal is a result. Don't make me write two incident reports.",
		"next": "as.with.next"
	},
	"as.with.help": {
		"speaker": "Tamsin",
		"text": "Good. Get somewhere familiar before you ask for a second set of eyes.",
		"next": "as.with.next"
	},
	"as.with.press": {
		"speaker": "Tamsin",
		"text": "You could, but you haven't got a reason to risk losing the exit. Try documenting it from somewhere you know.",
		"next": "as.with.next"
	},
	"as.with.next": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "as.c.with_retry",
				"label": "Try again",
				"target": "as.withdrawal"
			},
			{
				"id": "as.c.with_next",
				"label": "Finish exercises",
				"target": "as.done"
			}
		]
	},
	"as.done": {
		"speaker": "Anik",
		"text": "That's enough for today. None of these exercises decides whether you get an offer. You can ask us questions on your first shift if you choose to join.",
		"next": "exit.intake_complete"
	},
	"or.offer": {
		"speaker": "Nessa",
		"text": "We can offer you a trainee position with Local Contractor. Read the details. You don't have to accept today, or at all.",
		"next": "or.offer.details"
	},
	"or.offer.details": {
		"speaker": "",
		"text": "LOCAL CONTRACTOR — PROVISIONAL TRAINEE OFFER\nInitial company clearance: 1 (TRAINEE). One-time starter allowance: 150 game dollars, if not previously granted. Employer-provided starter dorm entitlement. Some assignments are dangerous; participation and accepting this offer are voluntary. You may withdraw from unsafe assignments. Fictional employment only; no real payment or agreement.",
		"next": "or.offer.menu"
	},
	"or.offer.menu": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "or.c.accept",
				"label": "Accept employment",
				"target": "exit.join"
			},
			{
				"id": "or.c.defer",
				"label": "Decide later",
				"target": "or.later"
			},
			{
				"id": "or.c.decline",
				"label": "Decline employment",
				"target": "or.no"
			}
		]
	},
	"or.later": {
		"speaker": "Nessa",
		"text": "Of course. The offer will be here if you return.",
		"next": "exit.defer"
	},
	"or.no": {
		"speaker": "Nessa",
		"text": "All right. Thank you for coming in. You can use the terminal and return if you change your mind.",
		"next": "exit.defer"
	},
	"or.join_error": {
		"speaker": "",
		"text": "Employment could not be confirmed. Check your current status before retrying. No additional allowance will be requested if you are already employed.",
		"next": "or.retry.menu"
	},
	"or.retry.menu": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "or.c.retry_join",
				"label": "Check status and try again",
				"target": "or.route"
			},
			{
				"id": "or.c.leave_join",
				"label": "Return to terminal",
				"target": "exit.defer"
			}
		]
	},
	"or.welcome": {
		"speaker": "Nessa",
		"text": "Welcome. We're small enough that you'll learn everyone's name and big enough to have three incompatible printers. Your terminal is your starting point.",
		"next": "or.nessa"
	},
	"or.nessa": {
		"speaker": "Nessa",
		"text": "Check assignments and your employee status there. Don't tell me something's safe; tell me what you checked.",
		"next": "or.anik"
	},
	"or.anik": {
		"speaker": "Anik",
		"text": "Intake and claims. The archive keeps what you actually discovered. If you stop a job, write why. Inconclusive is a perfectly respectable word.",
		"next": "or.ivo"
	},
	"or.ivo": {
		"speaker": "Ivo",
		"text": "Equipment. The staff shop is on the internal browser. Check the catalogue and balance before buying. Your belongings stay yours. You don't need to buy anything right now. Anomalous objects are not ordinary equipment; read handling instructions and ask before touching unfamiliar objects.",
		"next": "or.tamsin"
	},
	"or.tamsin": {
		"speaker": "Tamsin",
		"text": "Fieldwork. Some Stories look nothing like the last one. That doesn't make your equipment or your records disappear. If the corridor gets longer, we're allowed to be less ambitious. You can withdraw from an unsafe assignment and report why.",
		"next": "or.leda"
	},
	"or.leda": {
		"speaker": "Leda",
		"text": "I'm on dorms and dispatch. Your room's yours. You'll find it through the terminal. Laundry rules are on the board. If the shelf's crooked, blame me.",
		"next": "or.end"
	},
	"or.end": {
		"speaker": "Nessa",
		"text": "That's everyone. Get settled before you take an assignment, if you like. Nobody is timing you.",
		"next": "or.end.menu"
	},
	"or.end.menu": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "or.c.finish",
				"label": "Finish orientation and open terminal",
				"target": "exit.orientation_complete"
			},
			{
				"id": "or.c.recap",
				"label": "Hear the introductions again",
				"target": "or.welcome"
			},
			{
				"id": "or.c.pause",
				"label": "Return to terminal for now",
				"target": "exit.defer"
			}
		]
	},
	"or.save_error": {
		"speaker": "",
		"text": "Orientation could not be saved. Employment and any existing allowance remain as recorded. Retry the checkpoint or return to the terminal.",
		"next": "or.save.menu"
	},
	"or.save.menu": {
		"speaker": "",
		"text": "",
		"choices": [
			{
				"id": "or.c.retry_complete",
				"label": "Retry saving orientation",
				"target": "exit.orientation_complete"
			},
			{
				"id": "or.c.leave_complete",
				"label": "Return to terminal",
				"target": "exit.defer"
			}
		]
	}
}
